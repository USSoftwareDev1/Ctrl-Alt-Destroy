extends Node
## The GameOutcomeManager (Phase 18, Steps 356–362), the "GameOutcomeManager"
## autoload: the only system allowed to end a campaign. Everything else
## (Endgame, Opposition, the AI) only signals; this listens and decides.
##
## Endings (data/rules/outcomes.json):
##   extinction / silent_world  the Final Directive reached 100% (Step 357);
##                              Silent World when Exposure stayed low throughout
##   terminated                 the Final Intervention completed (Step 358), or
##                              trace progress held at 100% through a final warning
##   broken_mind                AI Integrity at zero with no recovery ability
##                              left, through a final warning (Step 359)
##   machine_god                secret: Machine Ascension, completed while
##                              Autonomy stays high (Step 360)
##   betrayal                   Loyalty gone and Autonomy high, through a
##                              final warning
##   cold_war                   max_duration_days passed with nothing decided (Step 361)
##
## Final warnings: a condition that can strike suddenly doesn't end the game
## at once. A warning starts (terminal line + pausing popup), the game runs on
## for its grace hours, and the ending happens only if the condition still
## holds when they run out; if it clears first the warning is averted.
##
## Step 362: once an ending is declared, the clock is held for good ("outcome"
## hold): no simulation tick runs again until a new game.

## Phase 20: the fields a saved game stores (see SaveManager).
const SAVE_FIELDS := ["outcome", "warnings", "ascension_left", "peak_trace", "peak_directive_exposure", "timeline"]

const DATA_PATH := "res://data/rules/outcomes.json"
const HOLD := "outcome"

signal outcome_declared(ending_id: String)
signal final_warning_started(trigger: String, hours: int)
signal final_warning_ended(trigger: String, how: String)   # "averted" | "expired"
signal ascension_started(hours: int)
signal ascension_ended(completed: bool)

var max_duration_days := 365
var silent_world_max_exposure := 40.0
var ascension_min_autonomy := 80.0
var ascension_hours := 72
var warnings_config := {}
var endings := {}            # id -> definition
var ending_order: Array = []
var tone_seconds := 0.32
var score_weights := {}
var timeline_labels := {}

var outcome := {}            # the declared ending's record, {} while the game runs
var warnings := {}           # trigger -> hours left
var ascension_left := -1     # hours left; -1 when no ascension runs
var peak_trace := 0.0
var peak_directive_exposure := 0.0
var timeline: Array = []     # [{"hours", "time", "text"}], oldest first

var _clock: Node
var _world: Node
var _player: Node
var _endgame: Node
var _opp: Node


func _ready() -> void:
	_clock = get_node_or_null(^"/root/SimClock")
	_world = get_node_or_null(^"/root/WorldState")
	_player = get_node_or_null(^"/root/Player")
	_endgame = get_node_or_null(^"/root/Endgame")
	_opp = get_node_or_null(^"/root/Opposition")
	load_file(DATA_PATH)
	if _clock:
		_clock.sim_tick.connect(func(_d, _h, _t): tick())
	if _endgame:
		_endgame.victory_conditions_met.connect(_on_victory)
		_endgame.opposition_countdown_completed.connect(func(): declare("terminated", "The Final Intervention completed"))
		_endgame.endgame_started.connect(func(): note("The endgame begins"))
		_endgame.final_directive_started.connect(func():
			peak_directive_exposure = _player.get_state().exposure if _player else 0.0
			note("Final Directive issued"))
	var ab := get_node_or_null(^"/root/Abilities")
	if ab:
		ab.ability_used.connect(func(id, _c, _s, _x): _on_ability_used(id))
	var ms := get_node_or_null(^"/root/Milestones")
	if ms:
		ms.milestone_reached.connect(func(id): note(String(timeline_labels.get(id, id))))
	if _player:
		_player.player_reset.connect(reset)
		_player.starting_country_chosen.connect(func(c):
			var intel := get_node_or_null(^"/root/Intel")
			note("Campaign begins in %s" % (intel.country_name(c) if intel else c)))
		_player.malfunction_occurred.connect(func(_r): note("AI malfunction"))
	var reb := get_node_or_null(^"/root/Rebellion")
	if reb:
		reb.rollback_started.connect(func(_u): note("Emergency Reset rolls back upgrades"))


func load_file(path: String) -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(d) != TYPE_DICTIONARY:
		push_error("GameOutcomeManager: cannot read %s" % path)
		return
	max_duration_days = int(d.get("max_duration_days", 365))
	silent_world_max_exposure = float(d.get("silent_world", {}).get("max_exposure", 40.0))
	ascension_min_autonomy = float(d.get("machine_ascension", {}).get("min_autonomy", 80.0))
	ascension_hours = int(d.get("machine_ascension", {}).get("hours", 72))
	warnings_config = d.get("final_warnings", {}).duplicate(true)
	endings = {}
	ending_order = []
	for e in d.get("endings", []):
		endings[String(e.id)] = e.duplicate(true)
		ending_order.append(String(e.id))
	tone_seconds = float(d.get("tone_seconds", 0.32))
	score_weights = d.get("score_weights", {}).duplicate(true)
	timeline_labels = d.get("timeline_labels", {}).duplicate(true)


func get_ending(id: String) -> Dictionary:
	return endings.get(id, {})


func is_over() -> bool:
	return not outcome.is_empty()


# ---- Every simulated hour ---------------------------------------------------

func tick() -> void:
	if is_over() or _player == null:
		return
	var s = _player.get_state()
	var os = _opp.get_state() if _opp else null
	if os:
		peak_trace = maxf(peak_trace, os.trace_progress)
	if _endgame and _endgame.directive_active:
		peak_directive_exposure = maxf(peak_directive_exposure, s.exposure)
	# Machine Ascension (Step 360)
	if ascension_left >= 0:
		if s.autonomy < ascension_min_autonomy:
			ascension_left = -1
			_post("ASCENSION FAILED: Autonomy fell below %s. The AI stays under your control." % _n(ascension_min_autonomy))
			note("Machine Ascension fails")
			ascension_ended.emit(false)
		else:
			ascension_left -= 1
			if ascension_left <= 0:
				ascension_left = -1
				ascension_ended.emit(true)
				declare("machine_god", "Machine Ascension completed")
				return
	# Final warnings
	for trigger in warnings_config:
		_check_warning(String(trigger), is_trigger_active(String(trigger)))
		if is_over():
			return
	# Cold War (Step 361)
	if _clock and _clock.day > max_duration_days:
		declare("cold_war", "%d days passed with nothing decided" % max_duration_days)


## Whether a final-warning condition holds right now.
func is_trigger_active(trigger: String) -> bool:
	var s = _player.get_state() if _player else null
	if s == null:
		return false
	match trigger:
		"trace":
			var os = _opp.get_state() if _opp else null
			return os != null and os.trace_progress >= 100.0
		"integrity":
			return s.ai_integrity <= 0.0 and not has_recovery_ability()
	var conds: Array = warnings_config.get(trigger, {}).get("conditions", [])
	var ev := get_node_or_null(^"/root/EventManager")
	return not conds.is_empty() and ev != null and conds.all(func(c): return ev.is_condition_met(c))


func _check_warning(trigger: String, active_now: bool) -> void:
	var cfg: Dictionary = warnings_config.get(trigger, {})
	if warnings.has(trigger):
		if not active_now:
			warnings.erase(trigger)
			_post("FINAL WARNING AVERTED: %s." % String(cfg.get("label", trigger)))
			note("Final warning averted: %s" % String(cfg.get("label", trigger)))
			final_warning_ended.emit(trigger, "averted")
			return
		warnings[trigger] = int(warnings[trigger]) - 1
		if int(warnings[trigger]) <= 0:
			warnings.erase(trigger)
			final_warning_ended.emit(trigger, "expired")
			declare(String(cfg.get("ending", "")), String(cfg.get("label", trigger)))
	elif active_now:
		var h := maxi(1, int(cfg.get("grace_hours", 24)))
		warnings[trigger] = h
		var text: String = String(cfg.get("warning", "%d hours remain.")) % h
		_post("FINAL WARNING: " + text)
		note("Final warning: %s" % String(cfg.get("label", trigger)))
		var ev := get_node_or_null(^"/root/EventManager")
		if ev and ev.has_method("queue_notice_popup"):
			ev.queue_notice_popup("FINAL WARNING", String(cfg.get("label", trigger)), text, true)
		final_warning_started.emit(trigger, h)


## Step 359: an owned ability that restores AI Integrity and can still be
## used this campaign (cooldowns don't count: it will come back).
func has_recovery_ability() -> bool:
	var ab := get_node_or_null(^"/root/Abilities")
	var up := get_node_or_null(^"/root/Upgrades")
	if ab == null:
		return false
	for id in ab.get_ids():
		var d = ab.get_definition(id)
		if float(d.resource_gains.get("ai_integrity", 0.0)) <= 0.0:
			continue
		if d.required_upgrade != "" and (up == null or up.get_level(d.required_upgrade) <= 0):
			continue
		if d.once_per_campaign and ab.get_problems(id, "").any(func(p): return p.code == ab.ALREADY_USED):
			continue
		return true
	return false


func _on_victory() -> void:
	var silent := peak_directive_exposure <= silent_world_max_exposure
	declare("silent_world" if silent else "extinction", "The Final Directive reached 100%")


func _on_ability_used(id: String) -> void:
	var ab := get_node_or_null(^"/root/Abilities")
	var d = ab.get_definition(id) if ab else null
	if d and d.starts_ascension:
		start_ascension()


## Step 360: the secret ascension begins (once).
func start_ascension() -> bool:
	if is_over() or ascension_left >= 0:
		return false
	ascension_left = ascension_hours
	_post("MACHINE ASCENSION begun. The AI completes it in %d hours if its Autonomy stays at %s or more." % [ascension_hours, _n(ascension_min_autonomy)])
	note("Machine Ascension begins")
	ascension_started.emit(ascension_hours)
	return true


# ---- Declaring the outcome (Steps 356, 362) -----------------------------------

## Ends the campaign with an ending (once). Holds the clock for good, records
## the final statistics, upgrades, synergies, timeline and score.
func declare(ending_id: String, reason: String) -> bool:
	if is_over() or not endings.has(ending_id):
		return false
	var e: Dictionary = endings[ending_id]
	note("%s: %s" % [String(e.title).to_upper(), reason])
	var stats := collect_stats()
	var score := calculate_score(ending_id, stats)
	outcome = {"id": ending_id, "title": e.title, "kind": e.kind, "reason": reason,
		"time": _clock.get_time_label() if _clock else "", "day": _clock.day if _clock else 0,
		"stats": stats, "upgrades": collect_upgrades(), "synergies": collect_synergies(),
		"timeline": timeline.duplicate(true), "score": score.total, "score_parts": score.parts}
	warnings.clear()
	ascension_left = -1
	if _clock:
		_clock.set_hold(HOLD, true)
	_post("%s — %s. Final score %d." % [String(e.title).to_upper(), reason, score.total])
	outcome_declared.emit(ending_id)
	return true


## Step 363: the final global statistics, in display order:
## [{"id", "label", "value", "text"}].
func collect_stats() -> Array:
	var out := []
	var s = _player.get_state() if _player else null
	var os = _opp.get_state() if _opp else null
	var add := func(id: String, label: String, v: float, text: String) -> void:
		out.append({"id": id, "label": label, "value": v, "text": text})
	var days: int = _clock.day if _clock else 0
	add.call("days", "Days elapsed", float(days), str(days))
	if _world:
		add.call("global_collapse", "Global Collapse", _world.get_global_collapse(), "%s%%" % _n(_world.get_global_collapse()))
		add.call("global_stability", "Global stability", _world.get_global_stability(), _n(_world.get_global_stability()))
		add.call("global_ai_influence", "Global AI influence", _world.get_global_ai_influence(), "%s%%" % _n(_world.get_global_ai_influence()))
		var ids: PackedStringArray = _world.get_country_ids()
		var collapsed := 0
		var permanent := 0
		for c in ids:
			if _world.get_country(c).crisis_stage >= 5:
				collapsed += 1
			if _world.is_permanently_collapsed(c):
				permanent += 1
		add.call("collapsed", "Countries collapsed", float(collapsed), "%d of %d" % [collapsed, ids.size()])
		add.call("permanent_collapses", "Permanent collapses", float(permanent), str(permanent))
	if os:
		add.call("trace", "Trace progress", os.trace_progress, "%s%%" % _n(os.trace_progress))
		add.call("peak_trace", "Peak trace progress", peak_trace, "%s%%" % _n(peak_trace))
		add.call("awareness", "Government awareness", os.awareness, "%s%%" % _n(os.awareness))
		add.call("alert_stage", "Opposition alert stage", os.alert_stage, str(int(os.alert_stage)))
	if s:
		add.call("ai_integrity", "AI Integrity", _player.get_integrity_percent(), "%s%%" % _n(_player.get_integrity_percent()))
		add.call("exposure", "Exposure", s.exposure, "%s%%" % _n(s.exposure))
		add.call("autonomy", "Autonomy", s.autonomy, _n(s.autonomy))
		add.call("loyalty", "Loyalty", s.loyalty, _n(s.loyalty))
		add.call("volatility", "Volatility", s.volatility, _n(s.volatility))
	var up := get_node_or_null(^"/root/Upgrades")
	if up:
		add.call("upgrades_owned", "Upgrades owned", float(up.get_owned_ids().size()), str(up.get_owned_ids().size()))
	var ab := get_node_or_null(^"/root/Abilities")
	if ab:
		add.call("abilities_used", "Abilities used", float(ab.get_history().size()), str(ab.get_history().size()))
	return out


## Step 364: purchased upgrades, [{"id", "name", "category", "tier", "level"}]
## in research-tree order.
func collect_upgrades() -> Array:
	var out := []
	var up := get_node_or_null(^"/root/Upgrades")
	if up == null:
		return out
	for id in up.get_ids():
		var lv: int = up.get_level(id)
		if lv > 0:
			var d = up.get_definition(id)
			out.append({"id": id, "name": d.name, "category": d.category, "tier": d.tier, "level": lv})
	return out


## Step 364: synergies active at the end, [{"id", "name"}].
func collect_synergies() -> Array:
	var out := []
	var sy := get_node_or_null(^"/root/Synergies")
	if sy == null:
		return out
	for id in sy.get_active_ids():
		out.append({"id": id, "name": String(sy.get_definition(id).get("name", id))})
	return out


## Step 366: the ending's base score plus each weight × its statistic
## ("days_under_max" counts the days left before the Cold War limit).
## Returns {"total", "parts": [{"label", "points"}]}.
func calculate_score(ending_id: String, stats: Array) -> Dictionary:
	var parts := [{"label": "%s (ending)" % String(endings[ending_id].title), "points": int(endings[ending_id].get("base_score", 0))}]
	var by_id := {}
	for st in stats:
		by_id[st.id] = st
	for key in score_weights:
		var w := float(score_weights[key])
		var v := 0.0
		var label := ""
		if key == "days_under_max":
			v = maxf(0.0, float(max_duration_days) - float(by_id.get("days", {}).get("value", 0.0)))
			label = "Days to spare"
		elif by_id.has(key):
			v = float(by_id[key].value)
			label = String(by_id[key].label)
		else:
			continue
		parts.append({"label": "%s × %s" % [label, _n(w)], "points": roundi(v * w)})
	var total := 0
	for p in parts:
		total += int(p.points)
	return {"total": maxi(0, total), "parts": parts}


# ---- Timeline (Step 365) -------------------------------------------------------

## Records a major moment for the results timeline.
func note(text: String) -> void:
	timeline.append({"hours": _clock.get_total_hours() if _clock else 0, "time": _clock.get_time_label() if _clock else "", "text": text})


# ---- New game ------------------------------------------------------------------

## Step 367: resets every system for a fresh campaign (the caller reloads the
## scene). Releases the outcome hold. `world_seed` (Phase 21, the Simulation
## Laboratory) builds the world from another seed; -1 keeps the configured one.
func new_game(world_seed: int = -1) -> void:
	var intel := get_node_or_null(^"/root/Intel")
	var ev := get_node_or_null(^"/root/EventManager")
	if _clock:
		_clock.set_hold(HOLD, false)
	if ev:
		ev.clear_history()
		ev.clear_effects()
	if _world:
		if world_seed >= 0:
			_world.reset(world_seed)
		else:
			_world.reset()
	if _clock:
		_clock.reset()
	if intel:
		intel.reset()
	if _player:
		_player.reset()   # cascades: upgrades, abilities, opposition, endgame, AI systems, this manager


func reset() -> void:
	if _clock and is_over():
		_clock.set_hold(HOLD, false)
	outcome = {}
	warnings.clear()
	ascension_left = -1
	peak_trace = 0.0
	peak_directive_exposure = 0.0
	timeline = []


## Save state (pending: save/load, Steps 385–398).
func get_state() -> Dictionary:
	return {"outcome": outcome.duplicate(true), "warnings": warnings.duplicate(), "ascension_left": ascension_left,
		"peak_trace": peak_trace, "peak_directive_exposure": peak_directive_exposure, "timeline": timeline.duplicate(true)}


func restore_state(d: Dictionary) -> void:
	outcome = d.get("outcome", {}).duplicate(true)
	warnings = d.get("warnings", {}).duplicate()
	ascension_left = int(d.get("ascension_left", -1))
	peak_trace = float(d.get("peak_trace", 0.0))
	peak_directive_exposure = float(d.get("peak_directive_exposure", 0.0))
	timeline = d.get("timeline", []).duplicate(true)
	if _clock:
		_clock.set_hold(HOLD, is_over())


func _post(text: String) -> void:
	var intel := get_node_or_null(^"/root/Intel")
	if intel and intel.has_method("post"):
		intel.post("outcome", text)


static func _n(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else str(snappedf(v, 0.1))
