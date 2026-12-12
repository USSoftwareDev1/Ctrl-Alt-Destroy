extends Node
## Keeps the player's stolen AI state for the whole game.
##
## Registered as the autoload "Player", so it is created once when the game
## starts and lives until it quits: switching screens, rebuilding the
## interface or reloading scenes never replaces it. It holds exactly one
## PlayerState, which starts at the initial values in config/player_config.tres.
##
## Income: every simulated hour (SimClock.sim_tick) adds data_per_hour Data
## (1 by default, set in config/player_config.tres). It is driven only by the
## simulation tick, never by frames or real time, so pausing stops it and
## 1×, 2× and 4× give exactly the same Data for the same number of hours.
## On top of that, each hour adds data_per_influence_point × global AI
## influence ("Influence income"), so Data grows faster as influence spreads.
##
## History: every change to a resource, whatever made it, is added to a
## ResourceHistory log with the simulation time (day, hour, total hours) and
## the reason given for it (e.g. "Hourly income", "Debug panel"). The log
## keeps the newest history_limit entries (config/player_config.tres) and can
## also print each change to the Output panel. reset() starts a new, empty log.
##
## Starting country: a new game waits (paused) for the player to choose one.
## choose_starting_country() gives that country starting_influence AI
## influence (5 by default, config/player_config.tres) through WorldState and
## resumes the simulation. It works once per game; reset() allows a new choice.
## From then on, every simulated hour adds AI influence to the starting
## country, up to 100. The amount is the base rate (0.25) times the growth
## modifier, slowed by the country's Security (see influence_growth_per_hour).
##
## Spread: every simulated hour, each country with at least spread_threshold
## AI influence (20 by default) generates influence in the countries it is
## linked to in WorldState's connectivity graph (see influence_spread.gd).
##
## Pure simulation code, no interface.

## Phase 20: the fields a saved game stores (see SaveManager).
const SAVE_FIELDS := ["starting_country_id", "_state", "integrity_volatility", "malfunction_cooldown", "_malfunctions", "_history", "rebirth_used"]

const PLAYER_STATE := preload("res://scripts/simulation/player_state.gd")
const RESOURCE_HISTORY := preload("res://scripts/simulation/resource_history.gd")
const INFLUENCE_SPREAD := preload("res://scripts/simulation/influence_spread.gd")

## Reason recorded for the hourly Data income.
const INCOME_REASON := "Hourly income"
## Reason recorded for the extra Data earned from global AI influence.
const INFLUENCE_INCOME_REASON := "Influence income"
## Reason recorded for AI Integrity regained each hour from upgrades.
const INTEGRITY_RECOVERY_REASON := "Integrity recovery"
const REGEN_REASON := "Regeneration"
## Reason recorded when Digital Rebirth restores AI Integrity.
const REBIRTH_REASON := "Digital Rebirth"
const REBIRTH_TEXT := "A hidden backup restores the AI: Integrity %s. Digital Rebirth is spent for this campaign."

## Phase 21 audit: emitted when Digital Rebirth prevents the AI's destruction.
signal ai_reborn(integrity: float)

## Phase 21 audit: Digital Rebirth has prevented one destruction this campaign.
var rebirth_used := false
## Reason recorded for Exposure lost each hour from upgrades.
const EXPOSURE_DECAY_REASON := "Exposure decay"
## Reason recorded for AI Integrity lost each hour to Integrity decay.
const INTEGRITY_DECAY_REASON := "Integrity decay"
## Reason recorded for Exposure gained each hour from world crises (e.g. a
## high Strategic Crisis meter).
const CRISIS_EXPOSURE_REASON := "World crisis"

## Emitted after reset() replaces the state with fresh starting values.
signal player_reset()
## Emitted whenever a resource or limit changes, whatever changed it (after
## it is recorded in the history). Systems that react to resource levels
## (e.g. conditional modifiers) listen to this.
signal resource_changed(resource: StringName, old_value: float, new_value: float, reason: String)
## Emitted once the player has chosen a starting country and the simulation
## has begun.
signal starting_country_chosen(country_id: String)

## Id of the country the player started in ("" until one is chosen).
var starting_country_id: String = ""

var _state: RefCounted
## (Step 328) The part of Volatility that low AI Integrity has added so far,
## tracked separately from every other source. Saved with the player (pending).
var integrity_volatility: float = 0.0
## (Step 329) Hours before another malfunction can occur (0 = none waiting).
var malfunction_cooldown: int = 0
var _malfunctions: Array = []   # malfunction history, oldest first
const MALFUNCTION_TEXT := "WARNING: AI malfunction detected."
## Emitted once per malfunction occurrence (Step 329) with its record:
## {"hours", "day", "hour", "time", "volatility", "integrity", "chance", "roll"}.
## Consequences connect here (Step 330); this system only decides and records.
signal malfunction_occurred(record: Dictionary)
const INTEGRITY_VOLATILITY_RISE_REASON := "Low AI Integrity"
const INTEGRITY_VOLATILITY_FALL_REASON := "AI Integrity recovering"
var _history: RefCounted
var _config: Resource
var _clock: Node


func _ready() -> void:
	_config = PLAYER_STATE.load_config()
	_clock = get_node_or_null(^"/root/SimClock")
	reset()
	if _clock:
		_clock.sim_tick.connect(_on_sim_tick)
	else:
		push_error("Player: SimClock not found; no hourly income")
	print("Player: created PlayerState %s" % str(_state.to_dict()))


## One simulated hour has passed: collect the hourly income and grow AI
## influence in the starting country.
func _on_sim_tick(_day: int, _hour: int, _total_hours: int) -> void:
	var passive := upgrade_factor(&"passive_data")
	_state.change_value(&"data", _config.data_per_hour * passive, INCOME_REASON)
	var bonus := influence_data_bonus() * passive * upgrade_factor(&"influence_data")
	if bonus > 0.0:
		_state.change_value(&"data", bonus, INFLUENCE_INCOME_REASON)
	regenerate()
	var recovery := maxf(0.0, _upgrade_value(&"integrity_recovery", 0.0))
	if recovery > 0.0:
		_state.change_value(&"ai_integrity", recovery, INTEGRITY_RECOVERY_REASON)
	var integrity_decay := maxf(0.0, _upgrade_value(&"integrity_decay", _config.integrity_decay_per_hour))
	if integrity_decay > 0.0:
		_state.change_value(&"ai_integrity", -integrity_decay, INTEGRITY_DECAY_REASON)
	var world := get_node_or_null(^"/root/WorldState")
	var crisis_exposure: float = maxf(0.0, world.get_world_value("exposure_per_hour", 0.0)) if world and world.has_method("get_world_value") else 0.0
	if crisis_exposure > 0.0:
		_state.change_value(&"exposure", crisis_exposure, CRISIS_EXPOSURE_REASON)
	var decay := get_exposure_decay()
	if decay > 0.0 and _state.exposure > 0.0:
		_state.change_value(&"exposure", -decay, EXPOSURE_DECAY_REASON)
	_grow_starting_influence()
	_spread_influence()
	update_integrity_volatility()
	check_malfunction(_total_hours)
	if _state.ai_integrity <= 0.0:
		_try_rebirth()   # e.g. the last recovery ability was used up while Integrity sat at 0


## Exposure lost this hour: exposure_decay_per_hour (config/player_config.tres)
## plus the "exposure_decay" statistic (Null Signature +0.15). Never below 0.
func get_exposure_decay() -> float:
	return maxf(0.0, _upgrade_value(&"exposure_decay", _config.exposure_decay_per_hour)) if _config else 0.0


## Compute and Energy regained this hour: compute_regen_per_hour and
## energy_regen_per_hour (config/player_config.tres) changed by the
## "compute_regen" / "energy_regen" statistics. Compute stops at Max Compute
## (PlayerState clamps it); Energy regeneration stops at energy_regen_limit.
func get_compute_regen() -> float:
	return maxf(0.0, _upgrade_value(&"compute_regen", _config.compute_regen_per_hour)) if _config else 0.0


func get_energy_regen() -> float:
	return maxf(0.0, _upgrade_value(&"energy_regen", _config.energy_regen_per_hour)) if _config else 0.0


func regenerate() -> void:
	var c := get_compute_regen()
	if c > 0.0 and _state.compute < _state.max_compute:
		_state.change_value(&"compute", minf(c, _state.max_compute - _state.compute), REGEN_REASON)
	var e := get_energy_regen()
	var room: float = _config.energy_regen_limit - _state.energy
	if e > 0.0 and room > 0.0:
		_state.change_value(&"energy", minf(e, room), REGEN_REASON)


## Value of an additive upgrade effect (base + every owned upgrade's modifiers),
## e.g. "integrity_recovery": AI Integrity regained per simulated hour.
func _upgrade_value(target: StringName, base: float) -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	return mods.get_value(String(target), base) if mods else base


## Multiplier from owned upgrades for one effect target (1 = no change), read
## from the Modifiers global: "passive_data" scales both hourly Data incomes,
## "influence_data" only the Data from global influence, "ai_growth" both
## influence growth and spread, "influence_growth" only growth inside the
## starting country, "propagation" only spread between countries.
func upgrade_factor(target: StringName) -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	return maxf(0.0, mods.get_value(String(target), 1.0)) if mods else 1.0


## The country's "influence_generation" multiplier (Step 314; ×1 normally,
## e.g. ×0.7 during Digital Exodus): scales its passive influence gains once
## per calculation. Never negative.
func generation_factor(country_id: String) -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	return maxf(0.0, mods.get_value_for("influence_generation", country_id, 1.0)) if mods else 1.0


## Countries with enough influence generate influence in the countries they
## are linked to (see influence_spread.gd). Amounts are worked out from this
## hour's values first, then applied in world order through WorldState.
func _spread_influence() -> void:
	var world := get_node_or_null(^"/root/WorldState")
	if world == null:
		return
	var gains: Dictionary = INFLUENCE_SPREAD.compute(world, world.get_connectivity(), _config, upgrade_factor(&"ai_growth") * upgrade_factor(&"propagation"), get_node_or_null(^"/root/Modifiers"))
	for id in world.get_country_ids():
		if gains.has(id):
			world.change_attribute(id, &"ai_influence", gains[id])


## Extra Data this hour from the player's global AI influence:
## data_per_influence_point × global AI influence (population-weighted
## average of every country's influence, 0–100). Worked out from the values at
## the start of the hour, before this hour's growth and spread.
func influence_data_bonus() -> float:
	var world := get_node_or_null(^"/root/WorldState")
	if world == null:
		return 0.0
	return maxf(0.0, _config.data_per_influence_point * world.get_global_ai_influence())


## Adds this hour's AI influence growth to the starting country (through
## WorldState, so it is announced and capped at 100). Does nothing until a
## starting country has been chosen, or once it reaches 100.
func _grow_starting_influence() -> void:
	if not has_starting_country():
		return
	var world := get_node_or_null(^"/root/WorldState")
	if world == null or not world.has_country(starting_country_id):
		return
	var country = world.get_country(starting_country_id)
	# Already at the limit: nothing to add (CountryState also clamps every
	# change at MAX_VALUE, so influence can never exceed 100).
	if country.ai_influence >= country.MAX_VALUE:
		return
	var amount: float = INFLUENCE_SPREAD.snap_gain(country.ai_influence, influence_growth_per_hour(country.security, _config, country.ai_influence) * upgrade_factor(&"ai_growth") * upgrade_factor(&"influence_growth") * generation_factor(starting_country_id), _config)
	if amount > 0.0:
		world.change_attribute(starting_country_id, &"ai_influence", amount)


## AI influence the starting country gains per simulated hour, following the
## growth model G = R × B × (1 − I/100):
##   R = base rate (starting_influence_per_hour)
##   B = growth modifier × (1 − security_resistance × Security / 100)
##   (1 − I/100) = diminishing returns on the country's current influence I
##                 (only when diminishing_returns is on)
## Never negative.
static func influence_growth_per_hour(security: float, config: Resource, current_influence: float = 0.0) -> float:
	var s := clampf(security, 0.0, 100.0) / 100.0
	var security_factor := clampf(1.0 - clampf(config.security_resistance, 0.0, 1.0) * s, 0.0, 1.0)
	return maxf(0.0, config.starting_influence_per_hour * maxf(0.0, config.influence_growth_modifier) * security_factor * INFLUENCE_SPREAD.diminishing_factor(current_influence, config))




## The player's single PlayerState. Always the same object until reset().
func get_state() -> RefCounted:
	return _state


## The log of resource changes for the current game (a ResourceHistory).
func get_history() -> RefCounted:
	return _history


## Replaces the state with a fresh one at its initial values (see
## config/player_config.tres) and starts a new, empty history.
func reset() -> void:
	starting_country_id = ""
	_history = RESOURCE_HISTORY.new(_config.history_limit if _config else 0)
	_state = PLAYER_STATE.new()
	_state.on_change = _record
	integrity_volatility = 0.0
	malfunction_cooldown = 0
	_malfunctions.clear()
	rebirth_used = false
	player_reset.emit()


# ---- Volatility from low AI Integrity (Phase 16, Step 328) -------------------

## AI Integrity as a percentage of its current effective maximum (0–100;
## 0 if the maximum is 0).
func get_integrity_percent() -> float:
	var mx: float = _state.max_ai_integrity
	return 0.0 if mx <= 0.0 else clampf(100.0 * _state.ai_integrity / mx, 0.0, 100.0)


## The Integrity-driven Volatility target now: 0 at or above the threshold
## (50%), rising in proportion below it to volatility_integrity_max (50) at 0%.
func get_integrity_volatility_target() -> float:
	var thr: float = maxf(0.0, _config.volatility_integrity_threshold)
	var p := get_integrity_percent()
	if thr <= 0.0 or p >= thr:
		return 0.0
	return maxf(0.0, _config.volatility_integrity_max) * (thr - p) / thr


## The overall Volatility the AI is heading for: its other sources plus the
## Integrity-driven target, within 0–100.
func get_volatility_target() -> float:
	return clampf(_state.volatility - integrity_volatility + get_integrity_volatility_target(), 0.0, 100.0)


## Volatility from every other source (start value, upgrades, events, …):
## the current value without the Integrity-driven part (never below 0).
func get_other_volatility() -> float:
	return maxf(0.0, _state.volatility - integrity_volatility)


## One simulated hour: the Integrity-driven part of Volatility moves toward
## its target by at most volatility_rise_per_hour up (0.5) or
## volatility_fall_per_hour down (0.25), never jumping. Other sources are
## never touched; the total stays within 0–100 (PlayerState clamps it).
## Returns the change made to Volatility.
func update_integrity_volatility() -> float:
	var target := get_integrity_volatility_target()
	var diff := target - integrity_volatility
	if absf(diff) < 1e-9:
		return 0.0
	var before: float = _state.volatility
	if diff > 0.0:
		var up := minf(diff, maxf(0.0, _config.volatility_rise_per_hour))
		var after: float = _state.change_value(&"volatility", up, INTEGRITY_VOLATILITY_RISE_REASON)
		integrity_volatility += after - before   # only what was really added (the total stops at 100)
	else:
		var down := minf(-diff, maxf(0.0, _config.volatility_fall_per_hour))
		integrity_volatility = maxf(0.0, integrity_volatility - down)
		_state.change_value(&"volatility", -down, INTEGRITY_VOLATILITY_FALL_REASON)
	return _state.volatility - before


# ---- AI malfunction chance (Phase 16, Step 329) ------------------------------
# Decides whether a malfunction occurs and records it; never applies its
# consequences (those connect to malfunction_occurred, Step 330).

## The base hourly chance (0–1): Volatility ÷ 100 × malfunction_chance_at_full_volatility.
func get_base_malfunction_chance() -> float:
	return clampf(_state.volatility / 100.0 * maxf(0.0, _config.malfunction_chance_at_full_volatility), 0.0, 1.0)


## The malfunction_chance modifier (×1 normally; ×1.5 with Low Integrity +
## Synthetic Consciousness, Step 217).
func get_malfunction_multiplier() -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	return maxf(0.0, mods.get_value("malfunction_chance", 1.0)) if mods else 1.0


## The hourly malfunction chance now (0–1): base × modifier, within 0–100%.
## 0 while the cooldown runs.
func get_malfunction_chance() -> float:
	if malfunction_cooldown > 0:
		return 0.0
	return clampf(get_base_malfunction_chance() * get_malfunction_multiplier(), 0.0, 1.0)


## The seeded roll (0–1) for one simulated hour: world seed and hour, so the
## same world gives the same malfunctions at any speed.
func malfunction_roll(total_hours: int) -> float:
	var world := get_node_or_null(^"/root/WorldState")
	var rng := RandomNumberGenerator.new()
	rng.seed = ("ai-malfunction:%d:%d" % [world.world_seed if world else 0, total_hours]).hash()
	return rng.randf()


## One simulated hour: counts the cooldown down, or rolls against the chance.
## A malfunction is recorded, announced in the terminal and signalled once,
## and starts the cooldown. Nothing else changes. Returns the record or {}.
func check_malfunction(total_hours: int) -> Dictionary:
	if malfunction_cooldown > 0:
		malfunction_cooldown -= 1
		return {}
	var chance := get_malfunction_chance()
	if chance <= 0.0:
		return {}
	var r := malfunction_roll(total_hours)
	if r >= chance:
		return {}
	var rec := {"hours": total_hours, "day": _clock.day if _clock else 0, "hour": _clock.hour if _clock else 0,
		"time": _clock.get_time_label() if _clock else "", "volatility": _state.volatility, "integrity": get_integrity_percent(),
		"chance": chance, "roll": r}
	_malfunctions.append(rec)
	malfunction_cooldown = maxi(0, _config.malfunction_cooldown_hours)
	var intel := get_node_or_null(^"/root/Intel")
	if intel and intel.has_method("post"):
		intel.post("malfunction", MALFUNCTION_TEXT)
	malfunction_occurred.emit(rec.duplicate())
	return rec


## Adds what a malfunction did (Step 330: the Malfunctions system's effect,
## its details and expiry) to the history record of the malfunction at
## `total_hours`.
func add_malfunction_details(total_hours: int, details: Dictionary) -> void:
	for i in range(_malfunctions.size() - 1, -1, -1):
		if int(_malfunctions[i].hours) == total_hours:
			_malfunctions[i]["consequence"] = details.duplicate(true)
			return


## Every malfunction this game, oldest first (copies).
func get_malfunction_history() -> Array:
	return _malfunctions.duplicate(true)


## Malfunction state for saving: {"cooldown", "history"}.
func get_malfunction_state() -> Dictionary:
	return {"cooldown": malfunction_cooldown, "history": _malfunctions.duplicate(true)}


func restore_malfunction_state(d: Dictionary) -> void:
	malfunction_cooldown = maxi(0, int(d.get("cooldown", 0)))
	_malfunctions = (d.get("history", []) as Array).duplicate(true)


## True once a starting country has been chosen this game.
func has_starting_country() -> bool:
	return starting_country_id != ""


## Makes `country_id` the starting country: gives it starting_influence AI
## influence and resumes the simulation clock. Returns false (and changes
## nothing) if a starting country was already chosen this game or the id
## isn't a map country.
func choose_starting_country(country_id: String) -> bool:
	if has_starting_country():
		return false
	var world := get_node_or_null(^"/root/WorldState")
	if world == null or not world.has_country(country_id):
		return false
	starting_country_id = country_id
	var before: float = world.get_country(country_id).ai_influence
	var after: float = world.change_attribute(country_id, &"ai_influence", _config.starting_influence)
	print("Player: starting country %s (AI influence %s → %s); simulation started" % [country_id, str(before), str(after)])
	if _clock:
		_clock.set_paused(false)
	starting_country_chosen.emit(country_id)
	return true


func _record(resource: StringName, old_value: float, new_value: float, reason: String) -> void:
	var total := 0
	var day := 1
	var hour := 0
	if _clock:
		total = _clock.get_total_hours()
		day = _clock.day
		hour = _clock.hour
	var e: Dictionary = _history.add(total, day, hour, resource, old_value, new_value, reason)
	if _config and _config.print_history:
		print("Player: " + RESOURCE_HISTORY.describe(e))
	resource_changed.emit(resource, old_value, new_value, reason)
	if resource == &"ai_integrity" and new_value <= 0.0 and old_value > 0.0:
		_try_rebirth()


## Digital Rebirth (Phase 21 audit): the "integrity_rebirth" statistic
## (Digital Rebirth +20; Synthetic Immortality synergy +15), read through the
## modifier manager. When AI Integrity falls to 0 and that would destroy the
## AI (no ability left that restores Integrity, the Broken Mind final-warning
## condition), the backup restores that much Integrity once per campaign.
## Only a restore: whether the game ends stays the GameOutcomeManager's call.
func get_rebirth_amount() -> float:
	return maxf(0.0, _upgrade_value(&"integrity_rebirth", 0.0))


func can_rebirth() -> bool:
	return not rebirth_used and get_rebirth_amount() > 0.0


func _try_rebirth() -> void:
	if not can_rebirth():
		return
	var gom := get_node_or_null(^"/root/GameOutcomeManager")
	if gom and gom.has_method("has_recovery_ability") and gom.has_recovery_ability():
		return   # a recovery ability can still save it: not destroyed
	rebirth_used = true
	var amount := get_rebirth_amount()
	_state.change_value(&"ai_integrity", amount, REBIRTH_REASON)
	var intel := get_node_or_null(^"/root/Intel")
	if intel and intel.has_method("post"):
		intel.post("ai_rebirth", REBIRTH_TEXT % _n(amount))
	ai_reborn.emit(amount)


static func _n(v: float) -> String:
	return str(int(v)) if v == roundf(v) else str(snappedf(v, 0.1))


## Phase 20: after a saved game is loaded: the restored state reports its changes again.
func _after_load() -> void:
	_state.on_change = _record
