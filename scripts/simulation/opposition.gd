extends Node
## Keeps the opposition's state for the whole game (Phase 12).
##
## Registered as the autoload "Opposition", so it is created once when the
## game starts and lives until it quits: switching screens, rebuilding the
## interface or reloading scenes never replaces it. It holds exactly one
## OppositionState. A new game (Player.player_reset) replaces it with a fresh
## one (reset()).
##
## Awareness: every simulated hour (SimClock.sim_tick) the opposition's
## awareness rises with the player's Exposure:
##   gain = Exposure × awareness_per_exposure_point × awareness_growth
## (awareness_per_exposure_point in config/opposition_config.tres; the
## "awareness_growth" modifier, e.g. Synthetic Consciousness +10%, ×1 without
## upgrades). No Exposure, no rise; it stops at 100. Driven only by sim ticks,
## so pausing stops it and every speed gives the same result.
##
## Alert stages: the six government alert stages (0 Unaware … 5 Final
## intervention) are defined in data/opposition/alert_stages.json, each with
## a configurable awareness threshold (0, 20, 40, 60, 80, 95% by default).
## Every simulated hour, after awareness grows, the alert stage becomes the
## highest stage whose threshold awareness has reached; a change is announced
## (alert_stage_changed) and printed. A new game starts at the stage its
## starting awareness gives. Hysteresis: a stage is reached at its threshold
## but only lost once awareness falls alert_stage_hysteresis points below it
## (5 by default, config/opposition_config.tres: stage 1 is reached at 20%
## and lost below 15%), so awareness hovering around a threshold can't make
## the stage bounce back and forth.
##
## Trace progress: once awareness exceeds trace_awareness_threshold (25% by
## default, config/opposition_config.tres), trace progress rises by the trace
## rate every simulated hour (after that hour's awareness growth): its base,
## trace_base_rate (0.05 by default), combined with every modifier on the
## "trace_rate" statistic (e.g. an opposition upgrade's +10%). At or below the threshold it doesn't move; it stops at 100.
##
## Defense budget: the opposition's own resource, its research currency,
## separate from the player's resources (nothing the player spends or earns
## touches it). Spend it with spend_budget() (all or nothing) and add to it
## with earn_budget(); each change is announced with its reason
## (budget_changed). It starts at start_defense_budget (config) every new game.
## Income: every simulated day (SimClock.sim_day_tick, the first hour of each
## new day) the opposition receives
##   defense_budget_per_day × the current alert stage's budget_multiplier
## (10 a day, config/opposition_config.tres; each stage's own multiplier in
## data/opposition/alert_stages.json: ×1, ×1.25, ×1.5, ×1.75, ×2, ×2.25 by
## default, so stage 0 → 10, stage 2 → 15, stage 5 → 22.5), recorded as
## "Daily defense budget". The higher the global emergency, the more it receives. Only
## simulated days count: pausing stops it and every speed gives the same.
##
## Research queue: the ordered list of technologies the opposition intends to
## research, first = current (OppositionState.research_queue). Add with
## queue_research() (no repeats), remove with remove_research(), read with
## get_research_queue() / get_current_research(); every change is announced
## (research_queue_changed). A new game starts with an empty queue. Which
## technologies exist, and researching them, come with later steps.
##
## Opposition upgrades: the coalition's own upgrades, defined in
## data/opposition/upgrades.json (same fields as the player's upgrades,
## parsed with UpgradeDefinition). An owned one registers its modifiers with
## the central modifier engine under the source "opposition:<id>" (never
## strengthened by the player's upgrade boost); removing it, or a new game,
## unregisters them. grant_upgrade() / remove_upgrade() give and take them
## directly.
##
## Research unlocked by alert stage: an opposition upgrade's optional
## "min_alert_stage" (0 by default) is the alert stage the world must have
## reached before the opposition can research it, so higher stages unlock
## additional research. Below it, the upgrade isn't available: it isn't
## scored, selected or purchasable. If the stage falls again, upgrades already
## owned are kept, but locked ones can't be bought until it rises again. When
## the stage rises, newly unlocked research is announced (research_unlocked)
## and printed.
##
## Automatic purchase: every simulated hour (after awareness and trace) the
## opposition selects the highest-scoring affordable research option (see the
## AI decision engine below; select_research()) and buys it: at most one per
## hour; equal scores keep file order. Each purchase is one transaction: the
## cost is spent all or nothing, then the upgrade is granted (its effect
## applies at once); recorded as "Opposition purchased <name>". Nothing
## affordable, nothing bought (it saves up). Only simulated hours count:
## nothing is bought before the game starts or while paused.
##
## Minimum research delay: after each purchase the opposition must wait
## min_research_delay_hours simulated hours (24 by default,
## config/opposition_config.tres) before it can purchase another technology,
## so it cannot buy continuously. The countdown
## (OppositionState.research_delay_hours) goes down by one every simulated
## hour, is saved with the state, and starts at 0 in a new game. While it
## runs, can_purchase() is false and nothing is selected or spent; a refused
## purchase never starts it.
##
## AI decision engine: scores the research available to the opposition (each
## upgrade it doesn't own whose prerequisites it owns, affordable or not)
## according to current game conditions; see OppositionDecisionEngine and
## data/opposition/decision_rules.json. Each upgrade's "ai_priority" ({base,
## weights}) in upgrades.json says how much each condition makes it
## attractive. get_available_research() / score_research() /
## rank_research() (best first); select_research() picks the highest-scoring
## affordable one, which the hourly purchase buys.
##
## Pure simulation code, no interface. The opposition's abilities are added by
## later steps.

const OPPOSITION_STATE := preload("res://scripts/simulation/opposition_state.gd")
const UPGRADE_DEFINITION := preload("res://scripts/simulation/upgrade_definition.gd")
const DECISION_ENGINE := preload("res://scripts/simulation/opposition_decision_engine.gd")
## Where the opposition's upgrade definitions come from.
const UPGRADES_PATH := "res://data/opposition/upgrades.json"
## Prefix of the Modifiers source an owned opposition upgrade registers under.
const SOURCE_PREFIX := "opposition:"
## Where the alert stages (names, thresholds, descriptions) come from.
const ALERT_STAGES_PATH := "res://data/opposition/alert_stages.json"

## Emitted when the alert stage changes (old, new).
signal alert_stage_changed(old_stage: int, new_stage: int)

var _alert_stages := []                 # [{stage, name, threshold, description}], by stage
var _alert_problems := PackedStringArray()

## Emitted after reset() replaces the state with a fresh one.
signal opposition_reset()
## Emitted whenever the research queue changes (an item added or removed, or
## the queue cleared).
signal research_queue_changed()
## Emitted whenever the defense budget changes through spend_budget() or
## earn_budget(), with why.
signal budget_changed(old_value: float, new_value: float, reason: String)

var _state: RefCounted
var _upgrade_defs := {}                 # id -> UpgradeDefinition
var _upgrade_order := PackedStringArray()
var _upgrade_problems := PackedStringArray()
var _ai_priorities := {}                # id -> {base, weights}
var _required_stage := {}               # id -> min_alert_stage

## Emitted when a rise in alert stage unlocks opposition research (ids).
signal research_unlocked(upgrade_ids: PackedStringArray, stage: int)
var _engine: RefCounted = DECISION_ENGINE.load_rules()

## Emitted when the opposition gains (true) or loses (false) an upgrade.
signal upgrade_changed(upgrade_id: String, owned: bool)


func _ready() -> void:
	load_alert_stages(ALERT_STAGES_PATH)
	load_upgrades(UPGRADES_PATH)
	reset()
	var player := get_node_or_null(^"/root/Player")
	if player:
		player.player_reset.connect(reset)
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): _on_sim_tick())
		clock.sim_day_tick.connect(func(_day): receive_daily_budget())
	print("Opposition: created OppositionState %s" % str(_state.to_dict()))
	print("Opposition: loaded %d upgrade(s) from %s%s" % [_upgrade_order.size(), UPGRADES_PATH, "" if _upgrade_problems.is_empty() else " with %d problem(s)" % _upgrade_problems.size()])
	for p in _upgrade_problems:
		print("Opposition:   ", p)
	print("Opposition: loaded %d alert stage(s) from %s%s" % [_alert_stages.size(), ALERT_STAGES_PATH, "" if _alert_problems.is_empty() else "; problems: " + "; ".join(_alert_problems)])
	print("Opposition: decision engine scores research on %d condition(s)%s" % [_engine.conditions.size(), "" if _engine.problems.is_empty() else "; rule problems: " + "; ".join(_engine.problems)])


## The single OppositionState. Always the same object until reset().
func get_state() -> RefCounted:
	return _state


## Awareness the opposition gains this hour from the player's Exposure
## (see the formula above). 0 without a player.
func awareness_gain_per_hour() -> float:
	var player := get_node_or_null(^"/root/Player")
	var state = player.get_state() if player else null
	if state == null:
		return 0.0
	var mods := get_node_or_null(^"/root/Modifiers")
	var growth: float = maxf(0.0, mods.get_value("awareness_growth", 1.0)) if mods else 1.0
	var rate: float = maxf(0.0, OPPOSITION_STATE.load_config().awareness_per_exposure_point)
	return maxf(0.0, state.get_value(&"exposure") * rate * growth)


## One simulated hour of awareness growth (called on every sim tick).
func grow_awareness() -> void:
	var gain := awareness_gain_per_hour()
	if gain > 0.0:
		_state.change_value(&"awareness", gain)


## True while awareness is above the configured trace threshold (trace
## progress is rising).
func is_tracing() -> bool:
	return _state.awareness > OPPOSITION_STATE.load_config().trace_awareness_threshold


## The base rate of trace progress per simulated hour (trace_base_rate in
## config/opposition_config.tres), never below 0.
func get_trace_base_rate() -> float:
	return maxf(0.0, OPPOSITION_STATE.load_config().trace_base_rate)


## The trace rate now: the base rate combined with every modifier on the
## "trace_rate" statistic (e.g. +10% from an opposition upgrade), within the
## statistic's limits. Never below 0.
func get_trace_rate() -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	var base := get_trace_base_rate()
	return maxf(0.0, mods.get_value("trace_rate", base)) if mods else base


## Trace progress gained this hour: the trace rate while awareness exceeds the
## threshold, otherwise 0.
func trace_gain_per_hour() -> float:
	return get_trace_rate() if is_tracing() else 0.0


## One simulated hour of trace progress (called on every sim tick, after
## awareness has grown).
func advance_trace() -> void:
	var gain := trace_gain_per_hour()
	if gain > 0.0:
		_state.change_value(&"trace_progress", gain)


func _on_sim_tick() -> void:
	grow_awareness()
	update_alert_stage()
	advance_trace()
	count_down_research_delay()
	auto_purchase()


## One simulated hour off the minimum research delay (called every sim tick,
## before the hourly purchase).
func count_down_research_delay() -> void:
	if _state.research_delay_hours > 0:
		_state.research_delay_hours -= 1


## Simulated hours before the opposition may purchase again (0 = now).
func get_research_delay() -> int:
	return _state.research_delay_hours


## The configured minimum research delay, in simulated hours (never below 0).
func get_min_research_delay() -> int:
	return maxi(0, OPPOSITION_STATE.load_config().min_research_delay_hours)


## The opposition's current defense budget.
func get_budget() -> float:
	return _state.defense_budget


## Spends `amount` of the defense budget if there is enough (all or nothing;
## see OppositionState.try_spend_budget). Returns true if spent.
func spend_budget(amount: float, reason: String = "Budget spent") -> bool:
	var before: float = _state.defense_budget
	if not _state.try_spend_budget(amount):
		return false
	if amount > 0.0:
		budget_changed.emit(before, _state.defense_budget, reason)
	return true


## Adds `amount` to the defense budget (refused if negative or invalid).
## Returns true if added.
func earn_budget(amount: float, reason: String = "Budget earned") -> bool:
	var before: float = _state.defense_budget
	if not _state.earn_budget(amount):
		return false
	if amount > 0.0:
		budget_changed.emit(before, _state.defense_budget, reason)
	return true


## Reason recorded for the daily income.
const DAILY_BUDGET_REASON := "Daily defense budget"


## Defense budget received each simulated day at the current alert stage
## (see the formula above; never below 0).
func get_daily_budget() -> float:
	var cfg: Resource = OPPOSITION_STATE.load_config()
	var base: float = maxf(0.0, cfg.defense_budget_per_day)
	return base * get_budget_multiplier()


## One simulated day's income (called at the start of every new day).
func receive_daily_budget() -> void:
	earn_budget(get_daily_budget(), DAILY_BUDGET_REASON)


## The research queue (a copy), first = current.
func get_research_queue() -> PackedStringArray:
	return _state.research_queue.duplicate() if _state else PackedStringArray()


## The technology at the front of the queue ("" if the queue is empty).
func get_current_research() -> String:
	return _state.research_queue[0] if _state and not _state.research_queue.is_empty() else ""


## Adds a technology id to the end of the queue. Refused (false, nothing
## changes) if the id is empty or invalid, or already queued.
func queue_research(tech_id: String) -> bool:
	tech_id = tech_id.strip_edges()
	if tech_id.is_empty() or not tech_id.is_valid_ascii_identifier() or _state.research_queue.has(tech_id):
		return false
	_state.research_queue.append(tech_id)
	research_queue_changed.emit()
	return true


## Removes a technology from the queue (wherever it is). False if it wasn't
## queued.
func remove_research(tech_id: String) -> bool:
	var i: int = _state.research_queue.find(tech_id)
	if i < 0:
		return false
	_state.research_queue.remove_at(i)
	research_queue_changed.emit()
	return true


## Empties the queue.
func clear_research_queue() -> void:
	if _state.research_queue.is_empty():
		return
	_state.research_queue.clear()
	research_queue_changed.emit()


# --- Alert stages -----------------------------------------------------------------

## Replaces the alert stages with the ones in `path`. Problems (missing
## fields, thresholds not starting at 0 or not rising, a stage count that
## doesn't match max_alert_stage + 1) are reported; with problems the stages
## are not replaced. Returns the number of stages.
func load_alert_stages(path: String) -> int:
	_alert_problems.clear()
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("stages")) != TYPE_ARRAY:
		_alert_problems.append("cannot read a \"stages\" list from %s" % path)
		return _alert_stages.size()
	return load_alert_stage_entries(parsed.stages)


## Replaces the alert stages with these (the file's "stages" shape), e.g. for
## tests. See load_alert_stages().
func load_alert_stage_entries(entries: Array) -> int:
	_alert_problems.clear()
	var list := []
	var last := -1.0
	for i in entries.size():
		var e = entries[i]
		if typeof(e) != TYPE_DICTIONARY or not e.has("threshold") or String(e.get("name", "")).strip_edges().is_empty():
			_alert_problems.append("stage %d: needs a name and a threshold" % i)
			continue
		var th := float(e.threshold)
		if i == 0 and th != 0.0:
			_alert_problems.append("stage 0 must have threshold 0")
		elif i > 0 and th <= last:
			_alert_problems.append("stage %d: threshold %s must be above stage %d's (%s)" % [i, th, i - 1, last])
		elif th > 100.0:
			_alert_problems.append("stage %d: threshold %s is above 100" % [i, th])
		if int(e.get("stage", i)) != i:
			_alert_problems.append("stage %d: listed as stage %s (stages must be in order from 0)" % [i, e.get("stage")])
		last = th
		var mult := 1.0
		if e.has("budget_multiplier"):
			if typeof(e.budget_multiplier) not in [TYPE_INT, TYPE_FLOAT] or float(e.budget_multiplier) < 0.0:
				_alert_problems.append("stage %d: budget_multiplier must be a number, 0 or more" % i)
			else:
				mult = float(e.budget_multiplier)
		list.append({"stage": i, "name": String(e.name), "threshold": th, "budget_multiplier": mult, "description": String(e.get("description", ""))})
	var max_stage: int = OPPOSITION_STATE.load_config().max_alert_stage
	if list.size() != max_stage + 1:
		_alert_problems.append("%d stage(s) defined, but max_alert_stage %d needs %d" % [list.size(), max_stage, max_stage + 1])
	if _alert_problems.is_empty():
		_alert_stages = list
	return _alert_stages.size()


## An alert stage's budget generation multiplier (the current stage's if
## `stage` is left out): its daily Defense Budget is defense_budget_per_day ×
## this. 1 if no stages are defined.
func get_budget_multiplier(stage: int = -1) -> float:
	if stage < 0:
		stage = _state.alert_stage
	return _alert_stages[stage].budget_multiplier if stage < _alert_stages.size() else 1.0


## The alert stages (copies), by stage: {stage, name, threshold,
## budget_multiplier, description}.
func get_alert_stages() -> Array:
	return _alert_stages.duplicate(true)


func get_alert_stage_problems() -> PackedStringArray:
	return _alert_problems.duplicate()


## The alert stage a given awareness gives: the highest stage whose threshold
## it has reached (0 if no stages are defined).
func alert_stage_for(awareness: float) -> int:
	var s := 0
	for st in _alert_stages:
		if awareness >= st.threshold:
			s = st.stage
	return s


## The current alert stage's name ("" if no stages are defined).
func get_alert_stage_name(stage: int = -1) -> String:
	if stage < 0:
		stage = _state.alert_stage
	return _alert_stages[stage].name if stage < _alert_stages.size() else ""


## The hysteresis buffer in awareness points (never below 0).
func get_alert_hysteresis() -> float:
	return maxf(0.0, OPPOSITION_STATE.load_config().alert_stage_hysteresis)


## The alert stage that follows `current` at this awareness, with the
## hysteresis buffer: it rises as soon as a higher threshold is reached, but
## each stage is only lost once awareness is more than the buffer below its
## threshold.
func next_alert_stage(current: int, awareness: float) -> int:
	var raw := alert_stage_for(awareness)
	if raw >= current:
		return raw
	var buffer := get_alert_hysteresis()
	var s := mini(current, _alert_stages.size() - 1)
	while s > 0 and awareness < _alert_stages[s].threshold - buffer:
		s -= 1
	return s


## Sets the alert stage from the current awareness (called every simulated
## hour after awareness grows), with the hysteresis buffer. Returns true if it
## changed.
func update_alert_stage() -> bool:
	if _alert_stages.is_empty():
		return false
	var old: int = _state.alert_stage
	var now := next_alert_stage(old, _state.awareness)
	if now == old:
		return false
	_state.alert_stage = now
	print("Opposition: alert stage %d → %d (%s)" % [old, _state.alert_stage, get_alert_stage_name()])
	alert_stage_changed.emit(old, _state.alert_stage)
	var unlocked := PackedStringArray()
	for s in range(old + 1, _state.alert_stage + 1):
		unlocked.append_array(get_research_unlocked_at(s))
	if not unlocked.is_empty():
		print("Opposition: alert stage %d unlocks research: %s" % [_state.alert_stage, ", ".join(Array(unlocked).map(func(i): return _upgrade_defs[i].name))])
		research_unlocked.emit(unlocked, _state.alert_stage)
	return true


# --- Opposition upgrades ---------------------------------------------------------

## Replaces the opposition's upgrade definitions with the ones in `path`.
## Invalid entries, and modifiers aimed at statistics not in the stat
## registry, are reported and skipped. Returns the number loaded.
func load_upgrades(path: String) -> int:
	_upgrade_defs.clear()
	_upgrade_order.clear()
	_upgrade_problems.clear()
	_ai_priorities.clear()
	_required_stage.clear()
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("upgrades")) != TYPE_ARRAY:
		_upgrade_problems.append("cannot read an \"upgrades\" list from %s" % path)
		return 0
	return _add_upgrade_entries(parsed.upgrades)


func _add_upgrade_entries(entries: Array) -> int:
	var mods := get_node_or_null(^"/root/Modifiers")
	for e in entries:
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var d = UPGRADE_DEFINITION.from_dict(e)
		var probs: PackedStringArray = d.validate()
		for m in d.modifiers:
			if mods and mods.registry and not mods.registry.has_stat(String(m.get("target", ""))):
				probs.append("'%s': '%s' isn't in the stat registry" % [d.id, m.get("target")])
		if d.id.is_empty() or _upgrade_defs.has(d.id) or not probs.is_empty():
			_upgrade_problems.append_array(probs if not probs.is_empty() else PackedStringArray(["entry '%s' skipped" % d.id]))
			continue
		_upgrade_defs[d.id] = d
		_upgrade_order.append(d.id)
		_ai_priorities[d.id] = _parse_priority(d.id, e.get("ai_priority", {}))
		_required_stage[d.id] = _parse_required_stage(d.id, e.get("min_alert_stage", 0))
	return _upgrade_order.size()


## Every opposition upgrade id, in file order.
func get_upgrade_ids() -> PackedStringArray:
	return _upgrade_order.duplicate()


## An opposition upgrade's definition (a copy), or null.
func get_upgrade_definition(id: String) -> RefCounted:
	return _upgrade_defs[id].copy() if _upgrade_defs.has(id) else null


func get_upgrade_problems() -> PackedStringArray:
	return _upgrade_problems.duplicate()


## True if the opposition owns this upgrade.
func owns_upgrade(id: String) -> bool:
	return _state.owned_upgrades.has(id)


## Gives the opposition an upgrade: it is owned and its modifiers are
## registered (the modifier engine recalculates at once). False if unknown or
## already owned.
func grant_upgrade(id: String) -> bool:
	if not _upgrade_defs.has(id) or owns_upgrade(id):
		return false
	_state.owned_upgrades.append(id)
	_register_upgrade(id)
	_refresh_modifiers("Opposition gained %s" % _upgrade_defs[id].name)
	upgrade_changed.emit(id, true)
	return true


## True if the opposition could buy this upgrade now: it exists, isn't owned,
## the alert stage has unlocked it,
## its prerequisites are owned by the opposition, the budget covers its cost,
## and the minimum research delay has run out.
func can_purchase(id: String) -> bool:
	var d = _upgrade_defs.get(id)
	if d == null or owns_upgrade(id) or _state.defense_budget < d.cost or _state.research_delay_hours > 0 or not is_research_unlocked(id):
		return false
	return _prerequisites_met(d)


func _prerequisites_met(d) -> bool:
	for p in d.prerequisites:
		if not Array(String(p).split("|", false)).any(func(o): return owns_upgrade(String(o).strip_edges())):
			return false
	return true


## Buys an upgrade with Defense Budget as one transaction: refused (false,
## nothing changes) unless can_purchase(); otherwise the cost is spent and the
## upgrade granted.
func purchase_upgrade(id: String) -> bool:
	if not can_purchase(id):
		return false
	var d = _upgrade_defs[id]
	if not spend_budget(d.cost, "Opposition purchased %s" % d.name):
		return false
	_state.research_delay_hours = get_min_research_delay()
	return grant_upgrade(id)


## Emitted when the opposition selects a research option (before buying it),
## with its score.
signal research_selected(upgrade_id: String, score: float)


## The highest-scoring affordable research option now (the first of
## rank_research() that the Defense Budget covers), or {} if none is
## affordable. Changes nothing.
func select_research() -> Dictionary:
	for r in rank_research():
		if can_purchase(r.id):
			return r
	return {}


## Selects the highest-scoring affordable research option and buys it (called
## every simulated hour). Returns the id bought, or "" if nothing was.
func auto_purchase() -> String:
	var best := select_research()
	if best.is_empty():
		return ""
	research_selected.emit(best.id, best.score)
	return best.id if purchase_upgrade(best.id) else ""


## Replaces the opposition's upgrade definitions with these (the file's
## "upgrades" shape), e.g. for tests; owned upgrades no longer defined are
## removed.
func load_upgrade_entries(entries: Array) -> int:
	_upgrade_defs.clear()
	_upgrade_order.clear()
	_upgrade_problems.clear()
	_ai_priorities.clear()
	_required_stage.clear()
	var n := _add_upgrade_entries(entries)
	for id in Array(_state.owned_upgrades):
		if not _upgrade_defs.has(id):
			remove_upgrade(id)
	return n


# --- Research unlocked by alert stage -----------------------------------------------

func _parse_required_stage(id: String, v) -> int:
	var max_stage: int = OPPOSITION_STATE.load_config().max_alert_stage
	if typeof(v) not in [TYPE_INT, TYPE_FLOAT] or float(v) != floorf(float(v)) or int(v) < 0 or int(v) > max_stage:
		_upgrade_problems.append("'%s': min_alert_stage must be a whole number from 0 to %d (got %s); using 0" % [id, max_stage, str(v)])
		return 0
	return int(v)


## The alert stage an opposition upgrade needs before it can be researched
## (0 if it doesn't say, or it isn't defined).
func get_required_alert_stage(id: String) -> int:
	return _required_stage.get(id, 0)


## True if the current alert stage has unlocked this upgrade's research.
func is_research_unlocked(id: String) -> bool:
	return _upgrade_defs.has(id) and _state.alert_stage >= get_required_alert_stage(id)


## Upgrades the alert stage `stage` unlocks (needing exactly that stage), in
## file order.
func get_research_unlocked_at(stage: int) -> PackedStringArray:
	var out := PackedStringArray()
	for id in _upgrade_order:
		if get_required_alert_stage(id) == stage:
			out.append(id)
	return out


# --- AI decision engine ---------------------------------------------------------

func _parse_priority(id: String, p) -> Dictionary:
	var out := {}
	if typeof(p) != TYPE_DICTIONARY:
		return out
	if p.has("base"):
		out["base"] = float(p.base)
	var before: int = _engine.problems.size()
	out["weights"] = _engine.clean_weights(p.get("weights", {}), "'%s' ai_priority" % id)
	_upgrade_problems.append_array(_engine.problems.slice(before))
	return out


## The decision engine (its conditions, defaults and rule problems).
func get_decision_engine() -> RefCounted:
	return _engine


## Research available to the opposition now: every upgrade it doesn't own
## whose prerequisites it owns (affordable or not), in file order.
func get_available_research() -> PackedStringArray:
	var out := PackedStringArray()
	for id in _upgrade_order:
		if not owns_upgrade(id) and is_research_unlocked(id) and _prerequisites_met(_upgrade_defs[id]):
			out.append(id)
	return out


## Scores one opposition technology under current game conditions:
## {id, name, score, base, conditions, parts}. Empty if it isn't defined.
func score_research(id: String) -> Dictionary:
	if not _upgrade_defs.has(id):
		return {}
	var d = _upgrade_defs[id]
	var conds: Dictionary = _engine.read_conditions(get_tree(), d.cost)
	var r: Dictionary = _engine.score(_ai_priorities.get(id, {}), conds)
	r["id"] = id
	r["name"] = d.name
	r["conditions"] = conds
	return r


## Scores every available technology, best first (equal scores keep file
## order).
func rank_research() -> Array:
	var out := []
	for id in get_available_research():
		out.append(score_research(id))
	var order := {}
	for i in _upgrade_order.size():
		order[_upgrade_order[i]] = i
	out.sort_custom(func(a, b): return a.score > b.score or (a.score == b.score and order[a.id] < order[b.id]))
	return out


## Takes an upgrade away: its modifiers are unregistered at once. False if
## it isn't owned.
func remove_upgrade(id: String) -> bool:
	var i: int = _state.owned_upgrades.find(id)
	if i < 0:
		return false
	_state.owned_upgrades.remove_at(i)
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods:
		mods.unregister_source(SOURCE_PREFIX + id)
	_refresh_modifiers("Opposition lost %s" % (_upgrade_defs[id].name if _upgrade_defs.has(id) else id))
	upgrade_changed.emit(id, false)
	return true


func _register_upgrade(id: String) -> void:
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods == null or not _upgrade_defs.has(id):
		return
	var source: String = SOURCE_PREFIX + id
	mods.unregister_source(source)   # never registered twice
	for m in _upgrade_defs[id].modifiers:
		var t := String(m.get("target", ""))
		var v := float(m.get("value", 0.0))
		match String(m.get("operation", "")):
			"add": mods.register_flat(source, t, v, 1, {}, false)
			"percent": mods.register_percent(source, t, v, 1, {}, false)
			"multiply": mods.register_multiplier(source, t, v, 1, {}, false)


func _refresh_modifiers(reason: String) -> void:
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods:
		mods.refresh(reason)


## Replaces the state with a fresh one (a new game): the old state's upgrade
## modifiers are unregistered.
func reset() -> void:
	var had := false
	if _state != null:
		var mods := get_node_or_null(^"/root/Modifiers")
		for id in _state.owned_upgrades:
			had = true
			if mods:
				mods.unregister_source(SOURCE_PREFIX + id)
	_state = OPPOSITION_STATE.new()
	if not _alert_stages.is_empty():
		_state.alert_stage = alert_stage_for(_state.awareness)
	if had:
		_refresh_modifiers("New game")
	opposition_reset.emit()
