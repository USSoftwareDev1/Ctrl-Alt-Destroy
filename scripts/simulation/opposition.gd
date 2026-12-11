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
## Timed research: buying a technology pays its cost at once (all or
## nothing) and starts researching it. It goes to the front of the research
## queue (the Intel screen's current research) and research_progress fills
## from 0 to 100% over its research_time in simulated hours, divided by the
## opposition's research speed (the "opposition_research_speed" statistic, ×1
## without modifiers, e.g. +10% from Threat Classification). When it reaches
## 100% the technology is gained and its effects apply. One technology at a
## time; a research_time of 0 completes at once. research_started /
## research_completed announce it.
##
## Recurring capabilities: a technology may unlock a "capability" (e.g.
## Regional Quarantine), a recurring action the opposition takes by itself
## once the research completes. Every interval_hours it activates (if it can):
## it picks its target (the fictional region, from data/world/country_info.json,
## with the highest average AI influence) and applies its modifiers there as
## temporary modifiers through the Modifiers engine for duration_hours, which
## the engine removes by itself when they expire. It never stacks with itself.
## Activation and expiry are posted to the terminal (Intel feed). All values
## are in the technology's "capability" in data/opposition/upgrades.json. Only
## simulated hours count. Its cooldown and active target are saved with the
## state; a new game, or losing the technology, ends it.
##
## Active abilities (data/opposition/abilities.json): actions the opposition
## takes by itself under the same kind of rules as the player's abilities.
## Each has a Defense Budget cost (the only opposition resource, shared with
## research), a cooldown, a minimum alert stage, technology prerequisites and
## optional conditions ("requires"). Using one is a single transaction: every
## requirement is checked first, then the cost is spent all or nothing, then
## its effect applies and its cooldown starts; a failed use spends nothing and
## starts no cooldown. Every simulated hour (after research and capabilities)
## the decision engine scores the abilities it can use now, by the same game
## conditions as research, and uses the best one if its score reaches
## ability_threshold (data/opposition/decision_rules.json): at most
## abilities_per_hour (1) per hour, equal scores in file order. It never
## spends Defense Budget set aside for research it has queued but not paid
## for. Every use is announced in the terminal, recorded in the budget history
## and in the decision log (developer inspector).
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

## Phase 20: the fields a saved game stores (see SaveManager).
const SAVE_FIELDS := ["_state", "_countdowns", "_ai_effect_left", "_capabilities", "_decision_log", "_event_unlocks"]

const OPPOSITION_STATE := preload("res://scripts/simulation/opposition_state.gd")
const UPGRADE_DEFINITION := preload("res://scripts/simulation/upgrade_definition.gd")
const DECISION_ENGINE := preload("res://scripts/simulation/opposition_decision_engine.gd")
## Prefix of the Modifiers source a recurring capability registers under.
const CAPABILITY_PREFIX := "opposition_capability:"
const COUNTRY_INFO_PATH := "res://data/world/country_info.json"
## What a recurring capability can target.
const CAPABILITY_TARGETS := ["most_influenced_region", "most_damaged_region", "player_ai"]
## Shown as the target of a capability aimed at the player's AI.
const PLAYER_AI_TARGET := "your AI"

## Emitted when a technology's countdown starts, and once when it reaches 0
## (it then holds at 0). Final Intervention's endgame countdown also emits
## endgame_countdown_started / endgame_countdown_completed. Nothing here ends
## the game: only the GameOutcomeManager (Phases 17–18) may declare an outcome.
signal countdown_started(countdown_id: String, hours: int)
signal countdown_completed(countdown_id: String)
signal endgame_countdown_started(hours: int)
signal endgame_countdown_completed()
## The countdown that is the opposition's endgame countdown.
const ENDGAME_COUNTDOWN_ID := "final_intervention"

var _countdowns := {}                   # upgrade id -> countdown dictionary
var _ai_effect_left := {}               # capability id -> hours its AI status effect had left last time we looked

## Emitted when a recurring capability activates (with its target) or ends.
signal capability_activated(capability_id: String, region: String, countries: PackedStringArray)
signal capability_ended(capability_id: String, region: String)

var _capabilities := {}                 # upgrade id -> capability dictionary
var _regions := {}                      # region name -> PackedStringArray of country ids (file order)
var _region_order := PackedStringArray()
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
var _requires_endgame := {}             # (Step 354) id -> true: researchable only during the endgame

## Emitted when a rise in alert stage unlocks opposition research (ids).
signal research_unlocked(upgrade_ids: PackedStringArray, stage: int)
var _engine: RefCounted = DECISION_ENGINE.load_rules()

## Emitted when the opposition gains (true) or loses (false) an upgrade.
signal upgrade_changed(upgrade_id: String, owned: bool)


func _ready() -> void:
	_load_regions(COUNTRY_INFO_PATH)
	load_alert_stages(ALERT_STAGES_PATH)
	load_upgrades(UPGRADES_PATH)
	load_abilities(ABILITIES_PATH)
	reset()
	var player := get_node_or_null(^"/root/Player")
	if player:
		player.player_reset.connect(reset)
	var clock := get_node_or_null(^"/root/SimClock")
	var mods_node := get_node_or_null(^"/root/Modifiers")
	if mods_node:
		mods_node.temporary_expired.connect(_on_temporary_expired)
	var ab_node := get_node_or_null(^"/root/Abilities")
	if ab_node:
		ab_node.effects_changed.connect(_on_ai_effects_changed)
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): _on_sim_tick())
		clock.sim_day_tick.connect(func(_day): receive_daily_budget())
	print("Opposition: created OppositionState %s" % str(_state.to_dict()))
	print("Opposition: loaded %d upgrade(s) from %s%s" % [_upgrade_order.size(), UPGRADES_PATH, "" if _upgrade_problems.is_empty() else " with %d problem(s)" % _upgrade_problems.size()])
	for p in _upgrade_problems:
		print("Opposition:   ", p)
	print("Opposition: loaded %d abilit%s from %s%s" % [_ability_order.size(), "y" if _ability_order.size() == 1 else "ies", ABILITIES_PATH, "" if _ability_problems.is_empty() else "; problems: " + "; ".join(_ability_problems)])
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


const ABILITIES_PATH := "res://data/opposition/abilities.json"
## Prefix of the Modifiers source an opposition ability's timed effect uses.
const ABILITY_PREFIX := "opposition_ability:"
const ABILITY_EFFECTS := ["modifiers", "repair_sectors", "research_progress", "opposition_stat", "player_resource"]
const ABILITY_REQUIRES := ["tracing", "researching", "damaged_sectors"]
## Most entries kept in the budget history and the decision log.
const HISTORY_LIMIT := 50
const DECISION_LOG_LIMIT := 30

## Emitted when the opposition uses an ability (with its decision score; -1
## if used directly) and when an ability's timed effect ends.
signal ability_used(ability_id: String, score: float)
signal ability_effect_ended(ability_id: String)
## Emitted whenever the decision engine records a decision (decision log).
signal decision_recorded(entry: Dictionary)

var _ability_defs := {}                 # id -> dictionary
var _ability_order := PackedStringArray()
var _ability_problems := PackedStringArray()
var _decision_log := []                 # newest first


func _on_sim_tick() -> void:
	grow_awareness()
	update_alert_stage()
	advance_trace()
	count_down_research_delay()
	advance_research()
	auto_purchase()
	run_capabilities()
	run_countdowns()
	run_abilities()


## Emitted when the opposition starts researching a technology it paid for.
signal research_started(upgrade_id: String)
## Emitted when a technology's research completes (it is gained).
signal research_completed(upgrade_id: String)


## Coalition unity now: the opposition's coalition_unity statistic combined
## with every modifier on the "coalition_unity" statistic (e.g. +10 from
## Unified Intelligence), within 0–100.
func get_coalition_unity() -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	var base: float = _state.coalition_unity if _state else 0.0
	return clampf(mods.get_value("coalition_unity", base), 0.0, 100.0) if mods else base


## Adaptation now: the opposition's adaptation statistic (0 at the start)
## combined with every modifier on "adaptation" (e.g. +20 from Defensive
## Learning), within 0–100. Sectors adapt to repeated status effects
## (1 + this / 100) times as fast (WorldState.get_adaptation_gain).
func get_adaptation() -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	var base: float = _state.adaptation if _state else 0.0
	return clampf(mods.get_value("adaptation", base), 0.0, 100.0) if mods else base


## Recovery efficiency now: the opposition's recovery_efficiency statistic
## combined with every modifier on "recovery_efficiency" (e.g. +20% from
## Restoration Initiative), within 0–100.
func get_recovery_efficiency() -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	var base: float = _state.recovery_efficiency if _state else 0.0
	return clampf(mods.get_value("recovery_efficiency", base), 0.0, 100.0) if mods else base


## The multiplier recovery efficiency puts on every sector's recovery:
## recovery efficiency ÷ recovery_efficiency_reference (×1 at the start).
func get_recovery_factor() -> float:
	var ref: float = maxf(1.0, OPPOSITION_STATE.load_config().recovery_efficiency_reference)
	return get_recovery_efficiency() / ref


## The opposition's research speed (×1 without modifiers; never below 0).
func get_research_speed() -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	return maxf(0.0, mods.get_value("opposition_research_speed", 1.0)) if mods else 1.0


## The technology being researched now ("" if none).
func get_active_research() -> String:
	return _state.active_research if _state else ""


func is_researching() -> bool:
	return get_active_research() != ""


## Simulated hours a technology takes at the current research speed (its
## research_time ÷ speed; 0 if it has none; INF if speed is 0).
func get_research_hours(id: String) -> float:
	var d = _upgrade_defs.get(id)
	if d == null or d.research_time <= 0.0:
		return 0.0
	var speed := get_research_speed()
	return INF if speed <= 0.0 else d.research_time / speed


## Hours left on the current research at the current speed (0 if none).
func get_research_hours_left() -> float:
	if not is_researching():
		return 0.0
	return get_research_hours(_state.active_research) * (100.0 - _state.research_progress) / 100.0


## Starts researching a paid-for technology: to the front of the queue,
## progress 0. A research_time of 0 completes it at once.
func _start_research(id: String) -> bool:
	_state.active_research = id
	_state.research_progress = 0.0
	var i: int = _state.research_queue.find(id)
	if i >= 0:
		_state.research_queue.remove_at(i)
	_state.research_queue.insert(0, id)
	research_queue_changed.emit()
	research_started.emit(id)
	if get_research_hours(id) <= 0.0:
		return _complete_research()
	return true


## One simulated hour of research (called every sim tick, before the hourly
## purchase): progress rises by 100% × speed ÷ research_time; at 100% the
## technology is gained.
func advance_research() -> void:
	if not is_researching():
		return
	var id: String = _state.active_research
	var d = _upgrade_defs.get(id)
	if d == null:
		_cancel_research()
		return
	var hours := get_research_hours(id)
	if is_inf(hours):
		return
	_state.research_progress = minf(100.0, _state.research_progress + (100.0 / hours if hours > 0.0 else 100.0))
	if _state.research_progress >= 100.0 - 1e-6:
		_complete_research()


func _complete_research() -> bool:
	var id: String = _state.active_research
	_state.active_research = ""
	_state.research_progress = 0.0
	remove_research(id)
	var ok := grant_upgrade(id)
	research_completed.emit(id)
	return ok


func _cancel_research() -> void:
	var id: String = _state.active_research
	_state.active_research = ""
	_state.research_progress = 0.0
	remove_research(id)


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
		_record_budget(-amount, reason)
		budget_changed.emit(before, _state.defense_budget, reason)
	return true


## Adds `amount` to the defense budget (refused if negative or invalid).
## Returns true if added.
func earn_budget(amount: float, reason: String = "Budget earned") -> bool:
	var before: float = _state.defense_budget
	if not _state.earn_budget(amount):
		return false
	if amount > 0.0:
		_record_budget(amount, reason)
		budget_changed.emit(before, _state.defense_budget, reason)
	return true


func _record_budget(change: float, reason: String) -> void:
	var clock := get_node_or_null(^"/root/SimClock")
	_state.budget_history.append({"time": clock.get_time_label() if clock else "", "change": change, "reason": reason, "balance": _state.defense_budget})
	while _state.budget_history.size() > HISTORY_LIMIT:
		_state.budget_history.remove_at(0)


## The opposition's resource history: its latest Defense Budget changes,
## oldest first (copies): [{"time", "change", "reason", "balance"}].
func get_budget_history() -> Array:
	return _state.budget_history.duplicate(true)


## Reason recorded for the daily income.
const DAILY_BUDGET_REASON := "Daily defense budget"


## Defense budget received each simulated day at the current alert stage
## (see the formula above; never below 0).
func get_daily_budget() -> float:
	var cfg: Resource = OPPOSITION_STATE.load_config()
	var base: float = maxf(0.0, cfg.defense_budget_per_day)
	var mods := get_node_or_null(^"/root/Modifiers")
	var income: float = maxf(0.0, mods.get_value("defense_budget_income", 1.0)) if mods else 1.0
	return base * get_budget_multiplier() * income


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
	_capabilities.clear()
	_countdowns.clear()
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
		if bool(e.get("requires_endgame", false)):
			_requires_endgame[d.id] = true
		if e.has("capability"):
			var cap = _parse_capability(d.id, e.capability)
			if not cap.is_empty():
				_capabilities[d.id] = cap
		if e.has("countdown"):
			var cd = _parse_countdown(d.id, e.countdown)
			if not cd.is_empty():
				_countdowns[d.id] = cd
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


## True if the opposition could buy this upgrade now: nothing else is being
## researched, it exists, isn't owned,
## the alert stage has unlocked it,
## its prerequisites are owned by the opposition, the budget covers its cost,
## and the minimum research delay has run out.
func can_purchase(id: String) -> bool:
	var d = _upgrade_defs.get(id)
	if d == null or owns_upgrade(id) or is_researching() or _state.defense_budget < d.cost or _state.research_delay_hours > 0 or not is_research_unlocked(id):
		return false
	return _prerequisites_met(d)


func _prerequisites_met(d) -> bool:
	for p in d.prerequisites:
		if not Array(String(p).split("|", false)).any(func(o): return owns_upgrade(String(o).strip_edges())):
			return false
	return true


## Buys an upgrade with Defense Budget as one transaction: refused (false,
## nothing changes) unless can_purchase(); otherwise the cost is spent and its
## research starts (gained when the research completes; at once if its
## research_time is 0).
func purchase_upgrade(id: String) -> bool:
	if not can_purchase(id):
		return false
	var d = _upgrade_defs[id]
	if not spend_budget(d.cost, "Opposition purchased %s" % d.name):
		return false
	_state.research_delay_hours = get_min_research_delay()
	return _start_research(id)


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
	_log_decision("research", best.id, best.name, best.score, "researched")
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
	var before_caps := _capabilities.duplicate()
	_capabilities.clear()
	_countdowns.clear()
	var n := _add_upgrade_entries(entries)
	for uid in before_caps:
		if not _capabilities.has(uid):
			_end_capability(before_caps[uid].id, false)
	if is_researching() and not _upgrade_defs.has(_state.active_research):
		_cancel_research()
	for id in Array(_state.owned_upgrades):
		if not _upgrade_defs.has(id):
			remove_upgrade(id)
	return n


# --- Active abilities ---------------------------------------------------------------

## Replaces the opposition's abilities with the ones in `path`. Invalid entries
## are reported and skipped. Returns the number loaded.
func load_abilities(path: String) -> int:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("abilities")) != TYPE_ARRAY:
		_ability_defs.clear()
		_ability_order.clear()
		_ability_problems = PackedStringArray(["cannot read an \"abilities\" list from %s" % path])
		return 0
	return load_ability_entries(parsed.abilities)


## Replaces the abilities with these (the file's "abilities" shape), e.g. for
## tests.
func load_ability_entries(entries: Array) -> int:
	_ability_defs.clear()
	_ability_order.clear()
	_ability_problems.clear()
	var mods := get_node_or_null(^"/root/Modifiers")
	var max_stage: int = OPPOSITION_STATE.load_config().max_alert_stage
	for e in entries:
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var id := String(e.get("id", "")).strip_edges()
		var probs := PackedStringArray()
		if id == "" or not id.is_valid_ascii_identifier() or _ability_defs.has(id):
			probs.append("ability '%s': missing, invalid or duplicate id" % id)
		if String(e.get("name", "")).strip_edges() == "":
			probs.append("ability '%s': needs a name" % id)
		for k in ["cost", "cooldown_hours", "duration_hours"]:
			if typeof(e.get(k, 0)) not in [TYPE_INT, TYPE_FLOAT] or float(e.get(k, 0)) < 0.0:
				probs.append("ability '%s': %s must be a number, 0 or more" % [id, k])
		var st = e.get("min_alert_stage", 0)
		if typeof(st) not in [TYPE_INT, TYPE_FLOAT] or int(st) < 0 or int(st) > max_stage:
			probs.append("ability '%s': min_alert_stage must be 0–%d" % [id, max_stage])
		for pr in e.get("prerequisites", []):
			for o in String(pr).split("|", false):
				if not _upgrade_defs.has(String(o).strip_edges()):
					probs.append("ability '%s': prerequisite '%s' isn't an opposition technology" % [id, o])
		for rq in e.get("requires", []):
			if String(rq) not in ABILITY_REQUIRES:
				probs.append("ability '%s': unknown requirement '%s' (use %s)" % [id, rq, ", ".join(ABILITY_REQUIRES)])
		var fx = e.get("effect", {})
		var ftype := String(fx.get("type", "")) if typeof(fx) == TYPE_DICTIONARY else ""
		if ftype not in ABILITY_EFFECTS:
			probs.append("ability '%s': effect type must be one of %s" % [id, ", ".join(ABILITY_EFFECTS)])
		elif ftype == "modifiers":
			if typeof(fx.get("modifiers")) != TYPE_ARRAY or fx.modifiers.is_empty() or float(e.get("duration_hours", 0)) < 1.0:
				probs.append("ability '%s': a modifiers effect needs modifiers and duration_hours of at least 1" % id)
			else:
				for m in fx.modifiers:
					if typeof(m) != TYPE_DICTIONARY or String(m.get("operation", "")) not in ["add", "percent", "multiply"] or typeof(m.get("value")) not in [TYPE_INT, TYPE_FLOAT]:
						probs.append("ability '%s': each modifier needs a target, an operation and a number" % id)
					elif mods and mods.registry and not mods.registry.has_stat(String(m.get("target", ""))):
						probs.append("ability '%s': '%s' isn't in the stat registry" % [id, m.get("target")])
		elif ftype == "repair_sectors" and (int(fx.get("sectors", 0)) < 1 or float(fx.get("health", 0)) <= 0.0):
			probs.append("ability '%s': repair_sectors needs sectors and health above 0" % id)
		elif ftype == "research_progress" and float(fx.get("percent", 0)) <= 0.0:
			probs.append("ability '%s': research_progress needs a percent above 0" % id)
		elif ftype == "opposition_stat" and (not OPPOSITION_STATE.STATS.has(StringName(String(fx.get("stat", "")))) or typeof(fx.get("amount")) not in [TYPE_INT, TYPE_FLOAT]):
			probs.append("ability '%s': opposition_stat needs one of the opposition's statistics and an amount" % id)
		elif ftype == "player_resource" and (String(fx.get("resource", "")) not in ["data", "compute", "energy", "ai_integrity", "exposure"] or typeof(fx.get("amount")) not in [TYPE_INT, TYPE_FLOAT]):
			probs.append("ability '%s': player_resource needs a resource (data, compute, energy, ai_integrity, exposure) and an amount" % id)
		if not probs.is_empty():
			_ability_problems.append_array(probs)
			continue
		var before: int = _engine.problems.size()
		var prio := {}
		var ap = e.get("ai_priority", {})
		if typeof(ap) == TYPE_DICTIONARY:
			if ap.has("base"):
				prio["base"] = float(ap.base)
			prio["weights"] = _engine.clean_weights(ap.get("weights", {}), "ability '%s' ai_priority" % id)
		_ability_problems.append_array(_engine.problems.slice(before))
		_ability_defs[id] = {"id": id, "name": String(e.name), "description": String(e.get("description", "")), "cost": float(e.get("cost", 0)),
			"cooldown_hours": int(e.get("cooldown_hours", 0)), "min_alert_stage": int(st), "prerequisites": PackedStringArray(e.get("prerequisites", [])),
			"duration_hours": int(e.get("duration_hours", 0)), "requires": PackedStringArray(e.get("requires", [])), "effect": fx.duplicate(true), "ai_priority": prio,
			"event_unlock": bool(e.get("event_unlock", false))}
		_ability_order.append(id)
	return _ability_order.size()


## Abilities unlocked by events (Step 322): id -> {"event", "time"}.
var _event_unlocks := {}


## Whether an event could unlock this ability now: it is defined, marked
## event_unlock, and not unlocked yet.
func can_unlock_ability(id: String) -> bool:
	return _ability_defs.has(id) and bool(_ability_defs[id].get("event_unlock", false)) and not _event_unlocks.has(id)


## Unlocks an event_unlock ability (Step 322). It is never used here: the
## decision engine decides when, under the usual cost, cooldown, stage and
## prerequisite rules. False (nothing changes) if it can't be unlocked.
func unlock_ability(id: String, event_name: String, time: String = "") -> bool:
	if not can_unlock_ability(id):
		return false
	_event_unlocks[id] = {"event": event_name, "time": time}
	return true


func is_event_unlocked(id: String) -> bool:
	return _event_unlocks.has(id)


func get_event_unlocks() -> Dictionary:
	return _event_unlocks.duplicate(true)


func restore_event_unlocks(unlocks: Dictionary) -> void:
	_event_unlocks = unlocks.duplicate(true)


func get_ability_ids() -> PackedStringArray:
	return _ability_order.duplicate()


func get_ability_definition(id: String) -> Dictionary:
	return _ability_defs.get(id, {}).duplicate(true)


func get_ability_problems() -> PackedStringArray:
	return _ability_problems.duplicate()


## Hours until an ability can be used again (0 = ready).
func get_ability_cooldown(id: String) -> int:
	return int(_state.ability_cooldowns.get(id, 0)) if _state else 0


## Defense Budget set aside for research the opposition has queued but not
## paid for yet (the research queue minus what is being researched, which is
## already paid). Abilities never spend it.
func get_research_reserve() -> float:
	var total := 0.0
	for tid in _state.research_queue:
		if tid != _state.active_research and _upgrade_defs.has(tid) and not owns_upgrade(tid):
			total += _upgrade_defs[tid].cost
	return total


## Why an ability can't be used now ([] = it can): unknown, alert stage,
## technology, requirement, cooldown, Defense Budget (after the research
## reserve).
func get_ability_blockers(id: String) -> PackedStringArray:
	var out := PackedStringArray()
	var d: Dictionary = _ability_defs.get(id, {})
	if d.is_empty():
		return PackedStringArray(["unknown ability"])
	if d.get("event_unlock", false) and not _event_unlocks.has(id):
		out.append("locked (an event unlocks it)")
	if _state.alert_stage < d.min_alert_stage:
		out.append("needs alert stage %d" % d.min_alert_stage)
	for pr in d.prerequisites:
		if not Array(String(pr).split("|", false)).any(func(o): return owns_upgrade(String(o).strip_edges())):
			out.append("needs %s" % " or ".join(Array(String(pr).split("|", false)).map(func(o): var k := String(o).strip_edges(); return _upgrade_defs[k].name if _upgrade_defs.has(k) else k)))
	for rq in d.requires:
		match String(rq):
			"tracing": if not is_tracing(): out.append("trace progress isn't rising")
			"researching": if not is_researching(): out.append("nothing is being researched")
			"damaged_sectors": if _damaged_sectors().is_empty(): out.append("no damaged sectors")
	if String(d.effect.type) == "modifiers":
		if get_ability_hours_left(id) > 0:
			out.append("already active")   # no stacking
		var mods := get_node_or_null(^"/root/Modifiers")
		if mods and d.effect.modifiers.all(func(m): return not mods.is_active(String(m.target))):
			var pend: String = mods.registry.get_pending_system(String(d.effect.modifiers[0].target)) if mods.registry else ""
			out.append("no gameplay effect yet (pending: %s)" % pend)   # never spend budget on a pending-only effect
	if String(d.effect.type) == "opposition_stat":
		var mods_s := get_node_or_null(^"/root/Modifiers")
		var sname := String(d.effect.stat)
		if mods_s and mods_s.registry and mods_s.registry.has_stat(sname) and not mods_s.is_active(sname):
			out.append("no gameplay effect yet (pending: %s)" % mods_s.registry.get_pending_system(sname))   # never spend budget on a pending-only effect
	var cd := get_ability_cooldown(id)
	if cd > 0:
		out.append("cooldown %d h" % cd)
	var reserve := get_research_reserve()
	var spare: float = _state.defense_budget - reserve
	if spare < d.cost:
		if reserve > 0.0:
			out.append("needs %s Defense Budget (%s spare after the research reserve)" % [_short(d.cost), _short(maxf(0.0, spare))])
		else:
			out.append("needs %s Defense Budget (has %s)" % [_short(d.cost), _short(maxf(0.0, spare))])
	return out


func can_use_ability(id: String) -> bool:
	return get_ability_blockers(id).is_empty()


## Scores an ability under current game conditions (as for research):
## {id, name, score, base, conditions, parts}.
func score_ability(id: String) -> Dictionary:
	var d: Dictionary = _ability_defs.get(id, {})
	if d.is_empty():
		return {}
	var conds: Dictionary = _engine.read_conditions(get_tree(), d.cost)
	var r: Dictionary = _engine.score(d.ai_priority, conds)
	r["id"] = id
	r["name"] = d.name
	r["conditions"] = conds
	return r


## Every ability that can be used now, scored, best first (equal scores: file
## order).
func rank_abilities() -> Array:
	var out := []
	for id in _ability_order:
		if can_use_ability(id):
			out.append(score_ability(id))
	var order := {}
	for i in _ability_order.size():
		order[_ability_order[i]] = i
	out.sort_custom(func(a, b): return a.score > b.score or (a.score == b.score and order[a.id] < order[b.id]))
	return out


## Uses an ability now as one transaction: refused (false; nothing spent, no
## cooldown) unless every requirement holds; otherwise its cost is spent,
## its effect applied and its cooldown started. `score` is recorded (-1 =
## used directly, not by the decision engine).
func use_ability(id: String, score: float = -1.0) -> bool:
	if not can_use_ability(id):
		return false
	var d: Dictionary = _ability_defs[id]
	if not spend_budget(d.cost, "Opposition used %s" % d.name):
		return false
	var what := _apply_ability_effect(d)
	if d.cooldown_hours > 0:
		_state.ability_cooldowns[id] = d.cooldown_hours
	_post("Opposition uses %s: %s" % [d.name, what])
	ability_used.emit(id, score)
	return true


func _apply_ability_effect(d: Dictionary) -> String:
	var fx: Dictionary = d.effect
	match String(fx.type):
		"modifiers":
			var mods := get_node_or_null(^"/root/Modifiers")
			var source: String = ABILITY_PREFIX + d.id
			mods.unregister_source(source)
			var parts := PackedStringArray()
			for m in fx.modifiers:
				mods.register_temporary(source, String(m.target), String(m.operation), float(m.value), "", d.duration_hours)
				parts.append(describe_capability_effects({"modifiers": [m]}))
			mods.refresh(d.name)
			return "%s for %d h." % [", ".join(parts), d.duration_hours]
		"repair_sectors":
			var world := get_node_or_null(^"/root/WorldState")
			var pool := _damaged_sectors()
			var rng := RandomNumberGenerator.new()
			var clock := get_node_or_null(^"/root/SimClock")
			rng.seed = ("opp:%d:%d:%s" % [world.world_seed if world else 0, clock.get_total_hours() if clock else 0, d.id]).hash()
			var picked := []
			while picked.size() < int(fx.sectors) and not pool.is_empty():
				picked.append(pool.pop_at(rng.randi() % pool.size()))
			var healed := 0.0
			for ps in picked:
				var before: float = world.get_country(ps[0]).get_sector(ps[1]).health
				healed += world.change_sector_health(ps[0], ps[1], float(fx.health)) - before
			return "%d damaged sector%s repaired (+%s Health in all)." % [picked.size(), "" if picked.size() == 1 else "s", _short(healed)]
		"opposition_stat":
			var stat := StringName(String(fx.stat))
			var before: float = _state.get_value(stat)
			_state.change_value(stat, float(fx.amount))
			return "%s %s%s (%s → %s)." % [OPPOSITION_STATE.LABELS.get(stat, String(stat)), "+" if float(fx.amount) >= 0 else "−", _short(absf(float(fx.amount))), _short(before), _short(_state.get_value(stat))]
		"player_resource":
			var player := get_node_or_null(^"/root/Player")
			var ps = player.get_state() if player else null
			if ps == null:
				return ""
			var res := StringName(String(fx.resource))
			var before: float = ps.get_value(res)
			ps.change_value(res, float(fx.amount), d.name)
			return "%s %s%s (%s → %s)." % [ps.LABELS.get(res, String(res)), "+" if float(fx.amount) >= 0 else "−", _short(absf(float(fx.amount))), _short(before), _short(ps.get_value(res))]
		"research_progress":
			var name_text: String = _upgrade_defs[_state.active_research].name
			_state.research_progress = minf(100.0, _state.research_progress + float(fx.percent))
			var txt := "%s%% of %s completed at once (now %s%%)." % [_short(float(fx.percent)), name_text, _short(floorf(_state.research_progress))]
			if _state.research_progress >= 100.0 - 1e-6:
				_complete_research()
			return txt
	return ""


## Every sector below full Health in the world, as [country id, sector id],
## in a fixed order.
func _damaged_sectors() -> Array:
	var world := get_node_or_null(^"/root/WorldState")
	var out := []
	if world == null:
		return out
	for cid in world.get_country_ids():
		var c = world.get_country(cid)
		for sid in c.get_sector_ids():
			if c.get_sector(sid).health < 100.0:
				out.append([cid, sid])
	return out


## Hours left on an ability's timed effect (0 if none is active).
func get_ability_hours_left(id: String) -> int:
	var mods := get_node_or_null(^"/root/Modifiers")
	var left := 0
	if mods:
		for r in mods.get_registered(ABILITY_PREFIX + id):
			left = maxi(left, int(r.get("hours_left", 0)))
	return left


## One simulated hour of abilities (called every sim tick, last): cooldowns
## count down; then the best usable ability is used if its score reaches the
## threshold, at most abilities_per_hour times.
func run_abilities() -> void:
	for id in _state.ability_cooldowns.keys():
		var left := int(_state.ability_cooldowns[id]) - 1
		if left <= 0:
			_state.ability_cooldowns.erase(id)
		else:
			_state.ability_cooldowns[id] = left
	for i in _engine.abilities_per_hour:
		var ranked := rank_abilities()
		if ranked.is_empty():
			return
		var best: Dictionary = ranked[0]
		if best.score < _engine.ability_threshold:
			_log_decision("ability", best.id, best.name, best.score, "not used: below the threshold %s" % _short(_engine.ability_threshold))
			return
		if use_ability(best.id, best.score):
			_log_decision("ability", best.id, best.name, best.score, "used")
		else:
			return


func _log_decision(kind: String, id: String, name_text: String, score: float, outcome: String) -> void:
	var clock := get_node_or_null(^"/root/SimClock")
	var entry := {"time": clock.get_time_label() if clock else "", "kind": kind, "id": id, "name": name_text, "score": score, "outcome": outcome}
	if not _decision_log.is_empty() and _decision_log[0].kind == kind and _decision_log[0].id == id and _decision_log[0].outcome == outcome and outcome.begins_with("not used"):
		_decision_log[0] = entry   # the same skipped decision hour after hour: keep only the latest
	else:
		_decision_log.push_front(entry)
	while _decision_log.size() > DECISION_LOG_LIMIT:
		_decision_log.pop_back()
	decision_recorded.emit(entry)


## The decision engine's latest decisions, newest first (copies):
## [{"time", "kind" (research | ability), "id", "name", "score", "outcome"}].
func get_decision_log() -> Array:
	return _decision_log.duplicate(true)


# --- Recurring capabilities ----------------------------------------------------------

func _load_regions(path: String) -> void:
	_regions.clear()
	_region_order.clear()
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("countries")) != TYPE_ARRAY:
		return
	for c in parsed.countries:
		var r := String(c.get("region", ""))
		if r == "":
			continue
		if not _regions.has(r):
			_regions[r] = PackedStringArray()
			_region_order.append(r)
		_regions[r].append(String(c.get("id", "")))


## The fictional regions (data/world/country_info.json), in file order.
func get_regions() -> PackedStringArray:
	return _region_order.duplicate()


func get_region_countries(region: String) -> PackedStringArray:
	return _regions.get(region, PackedStringArray()).duplicate()


func _parse_capability(uid: String, c) -> Dictionary:
	var probs := PackedStringArray()
	if typeof(c) != TYPE_DICTIONARY:
		_upgrade_problems.append("'%s': capability must be an object" % uid)
		return {}
	var mods := get_node_or_null(^"/root/Modifiers")
	for k in ["id", "name"]:
		if String(c.get(k, "")).strip_edges() == "":
			probs.append("'%s': capability needs a %s" % [uid, k])
	for k in ["interval_hours", "duration_hours"]:
		if typeof(c.get(k)) not in [TYPE_INT, TYPE_FLOAT] or float(c.get(k)) < 1.0:
			probs.append("'%s': capability %s must be a number of at least 1" % [uid, k])
	var target := String(c.get("target", ""))
	if target not in CAPABILITY_TARGETS:
		probs.append("'%s': capability target must be one of %s" % [uid, ", ".join(CAPABILITY_TARGETS)])
	if target == "player_ai":
		var ab := get_node_or_null(^"/root/Abilities")
		if String(c.get("ai_status_effect", "")) == "" or (ab and ab.get_ai_status_definition(String(c.ai_status_effect)).is_empty()):
			probs.append("'%s': capability needs an ai_status_effect from data/abilities/ai_status_effects.json" % uid)
	elif typeof(c.get("modifiers")) != TYPE_ARRAY or c.modifiers.is_empty():
		probs.append("'%s': capability needs modifiers" % uid)
	else:
		for m in c.modifiers:
			if typeof(m) != TYPE_DICTIONARY or String(m.get("operation", "")) not in ["add", "percent", "multiply"] or typeof(m.get("value")) not in [TYPE_INT, TYPE_FLOAT]:
				probs.append("'%s': capability modifier needs a target, an operation (add, percent, multiply) and a number" % uid)
			elif mods and mods.registry and not mods.registry.has_stat(String(m.get("target", ""))):
				probs.append("'%s': capability modifier target '%s' isn't in the stat registry" % [uid, m.get("target")])
	if not probs.is_empty():
		_upgrade_problems.append_array(probs)
		return {}
	var out: Dictionary = c.duplicate(true)
	out.interval_hours = int(c.interval_hours)
	out.duration_hours = int(c.duration_hours)
	if not out.has("verb"):
		out.verb = "affected"
	if not out.has("modifiers"):
		out.modifiers = []
	return out


func _parse_countdown(uid: String, c) -> Dictionary:
	if typeof(c) != TYPE_DICTIONARY or String(c.get("id", "")).strip_edges() == "" or String(c.get("name", "")).strip_edges() == "" or typeof(c.get("hours")) not in [TYPE_INT, TYPE_FLOAT] or float(c.get("hours")) < 1.0:
		_upgrade_problems.append("'%s': countdown needs an id, a name and hours (at least 1)" % uid)
		return {}
	return {"id": String(c.id), "name": String(c.name), "hours": int(c.hours)}


## The capability an opposition technology unlocks ({} if none).
func get_capability(upgrade_id: String) -> Dictionary:
	return _capabilities.get(upgrade_id, {}).duplicate(true)


## The capabilities the opposition has now (its owned technologies'), as
## [{upgrade, capability}] in file order.
func get_owned_capabilities() -> Array:
	var out := []
	for uid in _upgrade_order:
		if _capabilities.has(uid) and owns_upgrade(uid):
			out.append({"upgrade": uid, "capability": _capabilities[uid].duplicate(true)})
	return out


func is_capability_active(cap_id: String) -> bool:
	return _state.active_capabilities.has(cap_id)


## Hours until a capability may activate again (0 = ready).
func get_capability_cooldown(cap_id: String) -> int:
	return int(_state.capability_cooldowns.get(cap_id, 0))


## Hours left on an active capability (from its temporary modifiers; 0 if
## not active).
func get_capability_hours_left(cap_id: String) -> int:
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods == null or not is_capability_active(cap_id):
		return 0
	var eff := _ai_effect_of(cap_id)
	if eff != "":
		for e in _abilities_ai_effects():
			if e.effect_id == eff:
				return int(e.remaining)
		return 0
	var left := 0
	for r in mods.get_registered(CAPABILITY_PREFIX + cap_id):
		left = maxi(left, int(r.get("hours_left", 0)))
	return left


## The fictional region whose countries' infrastructure is most damaged on
## average (the lowest average infrastructure health; ties: the first in file
## order); "" if every region is at full health.
func most_damaged_region() -> String:
	var world := get_node_or_null(^"/root/WorldState")
	if world == null:
		return ""
	var best := ""
	var best_v := 100.0
	for r in _region_order:
		var total := 0.0
		var n := 0
		for cid in _regions[r]:
			if world.has_country(cid):
				total += world.get_infrastructure_health(cid)
				n += 1
		if n == 0:
			continue
		var avg := total / n
		if avg < best_v - 1e-9:
			best = r
			best_v = avg
	return best


func _abilities_ai_effects() -> Array:
	var ab := get_node_or_null(^"/root/Abilities")
	return ab.get_ai_status_effects() if ab else []


## The AI status effect a capability places ("" if it targets a region).
func _ai_effect_of(cap_id: String) -> String:
	for uid in _capabilities:
		if _capabilities[uid].id == cap_id and _capabilities[uid].target == "player_ai":
			return String(_capabilities[uid].ai_status_effect)
	return ""


## How long a counter-AI debuff of `hours` lasts on the player's AI: × the
## "counter_ai_debuff_duration" statistic (×1 normally; Adaptive Architecture
## −15%), rounded to whole hours, at least 1.
func get_counter_ai_duration(hours: int) -> int:
	var mods := get_node_or_null(^"/root/Modifiers")
	var f: float = maxf(0.0, mods.get_value("counter_ai_debuff_duration", 1.0)) if mods else 1.0
	return maxi(1, roundi(hours * f))


## The fictional region with the highest average AI influence (ties: the
## first in file order); "" if no country has any influence.
func most_influenced_region() -> String:
	var world := get_node_or_null(^"/root/WorldState")
	if world == null:
		return ""
	var best := ""
	var best_v := 0.0
	for r in _region_order:
		var total := 0.0
		var n := 0
		for cid in _regions[r]:
			var c = world.get_country(cid)
			if c:
				total += c.ai_influence
				n += 1
		if n == 0:
			continue
		var avg := total / n
		if avg > best_v:
			best = r
			best_v = avg
	return best


## One simulated hour of the recurring capabilities (called every sim tick,
## after research): cooldowns count down; a ready capability that isn't
## active activates.
## The countdown a technology starts ({} if none).
func get_countdown_definition(upgrade_id: String) -> Dictionary:
	return _countdowns.get(upgrade_id, {}).duplicate()


## A running or finished countdown's state ({"hours_left", "completed"}),
## or {} if it hasn't started.
func get_countdown(countdown_id: String) -> Dictionary:
	return _state.countdowns.get(countdown_id, {}).duplicate() if _state else {}


## Hours left on the opposition's endgame countdown (Final Intervention);
## -1 if it hasn't started.
func get_endgame_hours_left() -> int:
	var c := get_countdown(ENDGAME_COUNTDOWN_ID)
	return int(c.hours_left) if not c.is_empty() else -1


## Starts a technology's countdown (once: a countdown that has started is
## never restarted while the game lasts, even if the technology is lost and
## regained). Returns true if it started now.
func start_countdown(upgrade_id: String) -> bool:
	var cd: Dictionary = _countdowns.get(upgrade_id, {})
	if cd.is_empty() or not owns_upgrade(upgrade_id) or _state.countdowns.has(cd.id):
		return false
	_state.countdowns[cd.id] = {"hours_left": cd.hours, "completed": false}
	var days: float = cd.hours / 24.0
	_post("%s begins: %s remaining on the coalition's endgame countdown." % [cd.name, ("%s days" % _short(days)) if cd.hours % 24 == 0 else "%d h" % cd.hours])
	countdown_started.emit(cd.id, cd.hours)
	if cd.id == ENDGAME_COUNTDOWN_ID:
		endgame_countdown_started.emit(cd.hours)
	return true


## One simulated hour of every countdown (called every sim tick): owned
## technologies start theirs; running ones count down; at 0 a countdown emits
## its completion signal once and holds at 0. Nothing here ends the game.
func run_countdowns() -> void:
	var just_started := []
	for uid in _upgrade_order:
		if _countdowns.has(uid) and owns_upgrade(uid) and not _state.countdowns.has(_countdowns[uid].id):
			if start_countdown(uid):
				just_started.append(_countdowns[uid].id)   # it counts from the next hour
	for cid in _state.countdowns.keys():
		var c: Dictionary = _state.countdowns[cid]
		if c.completed or just_started.has(cid):
			continue
		if c.hours_left > 0:
			c.hours_left -= 1
		if c.hours_left <= 0:
			c.hours_left = 0
			c.completed = true
			countdown_completed.emit(cid)
			if cid == ENDGAME_COUNTDOWN_ID:
				endgame_countdown_completed.emit()


func run_capabilities() -> void:
	for entry in get_owned_capabilities():
		var cap: Dictionary = entry.capability
		var cd := get_capability_cooldown(cap.id)
		if cd > 0:
			_state.capability_cooldowns[cap.id] = cd - 1
			cd -= 1
		if cd <= 0 and not is_capability_active(cap.id):
			activate_capability(entry.upgrade)


## Activates an owned technology's capability now: its modifiers go on every
## country of its target region as temporary modifiers for duration_hours, and
## its cooldown restarts at interval_hours. Refused (false, nothing changes)
## if it is already active (no stacking) or has no target.
func activate_capability(upgrade_id: String) -> bool:
	var cap: Dictionary = _capabilities.get(upgrade_id, {})
	if cap.is_empty() or not owns_upgrade(upgrade_id) or is_capability_active(cap.id):
		return false
	if cap.target == "player_ai":
		return _activate_on_player(cap)
	var region := most_influenced_region() if cap.target == "most_influenced_region" else most_damaged_region()
	if region == "":
		return false
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods == null:
		return false
	var source: String = CAPABILITY_PREFIX + cap.id
	mods.unregister_source(source)   # never two at once
	var countries := get_region_countries(region)
	for cid in countries:
		for m in cap.modifiers:
			mods.register_temporary(source, String(m.target), String(m.operation), float(m.value), cid, cap.duration_hours)
	mods.refresh("%s: %s" % [cap.name, region])
	_state.active_capabilities[cap.id] = {"region": region, "countries": Array(countries)}
	_state.capability_cooldowns[cap.id] = cap.interval_hours
	_post("%s begins: %s %s for %d h (%s)." % [cap.name, region, cap.verb, cap.duration_hours, describe_capability_effects(cap)])
	capability_activated.emit(cap.id, region, countries)
	return true


## Places a capability's AI status effect on the player's AI (the existing
## AI status-effect system: Memory Purge can remove it; never stacked), for
## its duration × counter_ai_debuff_duration.
func _activate_on_player(cap: Dictionary) -> bool:
	var ab := get_node_or_null(^"/root/Abilities")
	if ab == null:
		return false
	var eff := String(cap.ai_status_effect)
	for e in ab.get_ai_status_effects():
		if e.effect_id == eff:
			return false   # already on the AI: no stacking
	var hours := get_counter_ai_duration(cap.duration_hours)
	if not ab.apply_ai_status_effect(eff, hours, SOURCE_PREFIX + cap.id):
		return false
	_state.active_capabilities[cap.id] = {"region": PLAYER_AI_TARGET, "countries": [], "effect": eff}
	_state.capability_cooldowns[cap.id] = cap.interval_hours
	_ai_effect_left[cap.id] = hours
	var def: Dictionary = ab.get_ai_status_definition(eff)
	_post("%s begins: %s %s for %d h (%s)." % [cap.name, def.get("name", eff), cap.verb, hours, describe_capability_effects(cap)])
	capability_activated.emit(cap.id, PLAYER_AI_TARGET, PackedStringArray())
	return true


## Ends AI-status capabilities whose effect is gone from the AI: expired (its
## time ran out) or removed early (e.g. Memory Purge). Called whenever the
## AI's effects change.
func _on_ai_effects_changed() -> void:
	if _state == null:
		return
	var present := {}
	for e in _abilities_ai_effects():
		present[e.effect_id] = int(e.remaining)
	for cap_id in _state.active_capabilities.keys():
		var eff := _ai_effect_of(cap_id)
		if eff == "":
			continue
		if present.has(eff):
			_ai_effect_left[cap_id] = present[eff]
			continue
		var expired: bool = int(_ai_effect_left.get(cap_id, 0)) <= 1
		_ai_effect_left.erase(cap_id)
		var ab := get_node_or_null(^"/root/Abilities")
		var nm: String = ab.get_ai_status_definition(eff).get("name", eff) if ab else eff
		_state.active_capabilities.erase(cap_id)
		_post("%s has %s; its drain on AI Integrity stops." % [nm, "expired" if expired else "been removed"])
		capability_ended.emit(cap_id, PLAYER_AI_TARGET)


## A capability's effects as text, e.g. "influence received −40%", or for an
## AI status effect "AI Integrity −1 per hour".
func describe_capability_effects(cap: Dictionary) -> String:
	var mods := get_node_or_null(^"/root/Modifiers")
	var parts := PackedStringArray()
	if cap.get("target", "") == "player_ai":
		var ab := get_node_or_null(^"/root/Abilities")
		var def: Dictionary = ab.get_ai_status_definition(String(cap.ai_status_effect)) if ab else {}
		for m in def.get("modifiers", []):
			if String(m.target) == "integrity_decay" and String(m.operation) == "add":
				parts.append("AI Integrity −%s per hour" % _short(float(m.value)))
			else:
				parts.append("%s %s%s" % [mods.get_label(String(m.target)).to_lower() if mods else String(m.target), "+" if float(m.value) >= 0 else "−", _short(absf(float(m.value)))])
		return ", ".join(parts)
	for m in cap.get("modifiers", []):
		var v := float(m.value)
		var txt: String
		match String(m.operation):
			"percent": txt = ("+" if v >= 0 else "−") + _short(absf(v)) + "%"
			"multiply": txt = "×" + _short(v)
			_: txt = ("+" if v >= 0 else "−") + _short(absf(v))
		parts.append("%s %s" % [mods.get_label(String(m.target)).to_lower() if mods else String(m.target), txt])
	return ", ".join(parts)


## A number without trailing zeros ("40", "1.5").
static func _short(v: float) -> String:
	var s := "%.4f" % v
	return s.rstrip("0").rstrip(".")


func _on_temporary_expired(source: String) -> void:
	if source.begins_with(ABILITY_PREFIX):
		var aid := source.trim_prefix(ABILITY_PREFIX)
		_post("%s has ended." % _ability_defs.get(aid, {}).get("name", aid))
		ability_effect_ended.emit(aid)
		return
	if source.begins_with(CAPABILITY_PREFIX):
		_end_capability(source.trim_prefix(CAPABILITY_PREFIX), true)


## Ends an active capability (expired, or stopped). `expired`: its modifiers
## already ran out.
func _end_capability(cap_id: String, expired: bool) -> void:
	if _state == null or not _state.active_capabilities.has(cap_id):
		return
	var info: Dictionary = _state.active_capabilities[cap_id]
	var eff := _ai_effect_of(cap_id)
	if eff != "":
		_state.active_capabilities.erase(cap_id)
		_ai_effect_left.erase(cap_id)
		var ab := get_node_or_null(^"/root/Abilities")
		if ab:
			ab.remove_ai_status_effect(eff)
		_post("%s has been removed; its drain on AI Integrity stops." % (ab.get_ai_status_definition(eff).get("name", eff) if ab else eff))
		capability_ended.emit(cap_id, PLAYER_AI_TARGET)
		return
	_state.active_capabilities.erase(cap_id)
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods and not expired:
		mods.unregister_source(CAPABILITY_PREFIX + cap_id)
		mods.refresh("%s ended" % cap_id)
	var name_text := cap_id
	for uid in _capabilities:
		if _capabilities[uid].id == cap_id:
			name_text = _capabilities[uid].name
	_post("%s of %s has ended." % [name_text, info.get("region", "")])
	capability_ended.emit(cap_id, String(info.get("region", "")))


func _post(text: String) -> void:
	var intel := get_node_or_null(^"/root/Intel")
	if intel and intel.has_method("post"):
		intel.post("opposition", text)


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
	if _requires_endgame.has(id):   # Step 354: Final Intervention waits for the endgame
		var eg := get_node_or_null(^"/root/Endgame")
		if eg == null or not eg.is_active():
			return false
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
		if not owns_upgrade(id) and id != get_active_research() and is_research_unlocked(id) and _prerequisites_met(_upgrade_defs[id]):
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
	if _capabilities.has(id):
		_end_capability(_capabilities[id].id, false)
		_state.capability_cooldowns.erase(_capabilities[id].id)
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
		for cap_id in _state.active_capabilities:
			had = true
			if mods:
				mods.unregister_source(CAPABILITY_PREFIX + cap_id)
		for aid in _ability_order:
			if mods and not mods.get_registered(ABILITY_PREFIX + aid).is_empty():
				had = true
				mods.unregister_source(ABILITY_PREFIX + aid)
		for id in _state.owned_upgrades:
			had = true
			if mods:
				mods.unregister_source(SOURCE_PREFIX + id)
	_state = OPPOSITION_STATE.new()
	_ai_effect_left.clear()
	_decision_log.clear()
	if not _alert_stages.is_empty():
		_state.alert_stage = alert_stage_for(_state.awareness)
	if had:
		_refresh_modifiers("New game")
	_event_unlocks.clear()
	opposition_reset.emit()
