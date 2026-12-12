extends Node
## Simulation state of the whole world: one independent CountryState for each
## map country.
##
## Isolation: every country has its own CountryState object holding plain
## numbers, so changing one country can never change another. Lists handed
## out (get_country_ids, get_all) are copies; editing them doesn't affect the
## world. tests/country_isolation_test.gd checks this exhaustively.
##
## Pure simulation code, no interface. Registered as the autoload "WorldState".
## The list of map countries comes from data/world/regions.json (the same file
## that defines the map), so every selectable country gets exactly one state.
## Map country ids are read in file order and states are created in that
## order, so the world is built identically every time.
##
## Each state is filled with fictional starting attributes by CountryGenerator,
## from the seed and ranges in config/country_generation_config.tres. The same
## seed always gives the same starting world.
##
## The world also has an abstract connectivity graph between countries
## (ConnectivityGraph): which countries are linked comes from
## data/world/connections.json, and each link's strength is a fictional weight
## drawn from the same world seed (config/connectivity_config.tres).
##
## Every country also gets its own fictional infrastructure sectors: one
## independent SectorState per entry in data/world/sectors.json.

## Phase 20: the fields a saved game stores (see SaveManager).
const SAVE_FIELDS := ["world_seed", "_states", "_meters", "_damaged", "_last_global_stability", "_initial_raw_collapse"]

const COUNTRY_STATE := preload("res://scripts/simulation/country_state.gd")
const GENERATOR := preload("res://scripts/simulation/country_generator.gd")
const GLOBAL_STATS := preload("res://scripts/simulation/global_stats.gd")
const CONNECTIVITY_GRAPH := preload("res://scripts/simulation/connectivity_graph.gd")

const SECTOR_STATE := preload("res://scripts/simulation/sector_state.gd")

## Where the list of map countries comes from.
const REGIONS_PATH := "res://data/world/regions.json"
## The six regional crisis stages and their modifiers (Phase 14).
const CRISIS_STAGES_PATH := "res://data/world/crisis_stages.json"
## Modifiers sources: one per country for its stage modifiers, one per stage
## for its proportional world-wide penalty.
const CRISIS_SOURCE_PREFIX := "crisis:"
const CRISIS_SHARE_PREFIX := "crisis_share:"
const RECOVERY_SOURCE_PREFIX := "recovery:"
## Modifiers source of a country's gameplay statuses (Step 286), and of the
## world-wide share modifiers of each global_share effect.
const STATUS_SOURCE_PREFIX := "status:"
## Stacking group of the per-country status modifiers (Step 291): their
## combined multiplier per statistic is limited by the modifier manager.
const STATUS_GROUP := "status"
const STATUS_SHARE_PREFIX := "status_share:"

## Emitted when a country's crisis stage changes (old, new).
signal crisis_stage_changed(country_id: String, old_stage: int, new_stage: int)
## Emitted once when a country enters the (temporary) Collapsed state, and
## once when it leaves it. Neither ends the game.
signal country_collapsed(country_id: String)
signal country_collapse_ended(country_id: String)
## A country has stayed Collapsed for permanent_collapse_hours in a row and is
## now considered permanently collapsed (emitted once per country per campaign).
signal country_permanently_collapsed(country_id: String)
## The Recovering status began / ended. reason: "recovered" (pressure fell
## below recovery_end_pressure), "damage" (new sector damage) or "permanent"
## (it collapsed permanently).
signal recovery_started(country_id: String)
signal recovery_ended(country_id: String, reason: String)
## Emitted when a country gains (true) or loses (false) a gameplay status
## (Step 286: Volatile).
signal country_status_changed(country_id: String, status_id: String, active: bool)
## Emitted when a status gains or loses a stacked instance while staying
## active (Step 292).
signal status_stacks_changed(country_id: String, status_id: String, stacks: int)

## Countries whose sectors lost Health since the last hour (cleared hourly).
var _damaged := {}

var _crisis_stages := []                # [{stage, id, name, min_pressure, description, modifiers, share_modifiers, collapse}]
var _crisis_problems := PackedStringArray()
## Where the list of infrastructure sectors comes from.
const SECTORS_PATH := "res://data/world/sectors.json"
## Where the timed status effect definitions come from.
const STATUS_EFFECTS_PATH := "res://data/world/status_effects.json"
const STATUS_EFFECT := preload("res://scripts/simulation/status_effect.gd")
## Fictional world meters (e.g. the Strategic Crisis meter).
const WORLD_METERS_PATH := "res://data/world/world_meters.json"

var _states := {}                       # id -> CountryState
var _ids := PackedStringArray()         # map country ids, in file order
var _sectors := []                      # [{id, name}] from sectors.json, in file order
var _status_thresholds := []            # from sectors.json, highest min_health first
var _effect_defs := {}                  # effect id -> definition, from status_effects.json
var _meter_defs := []                   # world meter definitions, from world_meters.json
var _meters := {}                       # meter id -> value (0–100)


## Emitted after a country's attribute is changed through change_attribute().
signal country_changed(country_id: String, attribute: StringName, new_value: float)
## Emitted after a sector's Health is changed through change_sector_health().
signal sector_changed(country_id: String, sector_id: StringName, new_health: float)
## Emitted when a timed status effect is placed on a sector (also when an
## effect it already had is restarted).
signal status_effect_applied(country_id: String, sector_id: StringName, effect_id: StringName)
## Emitted when a status effect leaves a sector: expired = true when its time
## ran out, false when it was removed early.
signal status_effect_ended(country_id: String, sector_id: StringName, effect_id: StringName, expired: bool)
## Emitted after reset() rebuilds the world.
signal world_reset()
## Emitted when a world meter changes.
signal meter_changed(meter_id: String, value: float)
## Emitted when a world meter rises to one of its thresholds: the narrative
## text for the Intel feed and the world event it starts ("" = none).
signal meter_threshold_crossed(meter_id: String, at: float, text: String, world_event: String)
## Emitted when global stability changes (after reset or a change through
## change_attribute that alters it).
signal global_stability_changed(value: float)

## Seed used to generate the current world.
var world_seed: int = 0


var _last_global_stability := -1.0
var _graph: RefCounted


func _ready() -> void:
	reset()
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): _on_sim_tick())
	print("WorldState: created %d country states (seed %d, checksum %d)" % [_ids.size(), world_seed, checksum()])
	print("WorldState: global stability %.2f" % get_global_stability())
	if CONNECTIVITY_GRAPH.load_config().print_summary:
		print("WorldState: connectivity graph with %d links between %d countries (connected: %s, checksum %d)" % [_graph.get_link_count(), _ids.size(), str(_graph.is_fully_connected()), _graph.checksum()])


## Global stability: every country's stability averaged, weighted by its
## population weight (see GlobalStats and config/global_stats_config.tres).
## Calculated fresh from the current values each time, so it is always up to date.
func get_global_stability() -> float:
	return GLOBAL_STATS.global_stability(get_all())


## Global AI influence (0–100): every country's AI influence averaged,
## weighted by its population weight (see GlobalStats). Calculated fresh from
## the current values each time.
func get_global_ai_influence() -> float:
	return GLOBAL_STATS.global_ai_influence(get_all())


## A country's collapse score (0–100): an even blend (weights in
## config/crisis_config.tres) of its instability (100 − stability) and its
## Crisis Pressure; a country in the Collapsed state counts as
## collapsed_country_score (100). -1 if the country is unknown.
func get_country_collapse_score(country_id: String, cfg: Resource = null) -> float:
	var c = get_country(country_id)
	if c == null:
		return -1.0
	if cfg == null:
		cfg = load_crisis_config()
	if is_collapse_stage(c.crisis_stage):
		return clampf(cfg.collapsed_country_score, 0.0, 100.0)
	var wi: float = maxf(0.0, cfg.collapse_instability_weight)
	var wp: float = maxf(0.0, cfg.collapse_pressure_weight)
	if wi + wp <= 0.0:
		return 0.0
	var instability: float = 100.0 - float(c.get(stability_attribute()))
	return clampf((wi * instability + wp * c.crisis_pressure) / (wi + wp), 0.0, 100.0)


## The raw global collapse (0–100): every country's collapse score averaged,
## weighted by its population weight (the weight global stability uses).
## Calculated fresh each time. A calm world is not 0 here (about 20, half its
## average instability); see get_global_collapse() for the normalised value.
func get_raw_global_collapse() -> float:
	var cfg: Resource = load_crisis_config()
	var weight_attr: StringName = load(GLOBAL_STATS.CONFIG_PATH).weight_attribute
	var total := 0.0
	var weights := 0.0
	var plain := 0.0
	for id in _ids:
		var score := get_country_collapse_score(id, cfg)
		var w: float = _states[id].get_value(weight_attr)
		total += score * w
		weights += w
		plain += score
	if _ids.is_empty():
		return 0.0
	return total / weights if weights > 0.0 else plain / _ids.size()


## The raw global collapse when this campaign began (captured once by reset(),
## never recalculated during the campaign). Part of the saved game when saving
## exists (pending_dependencies.json).
var _initial_raw_collapse: float = 0.0


func get_initial_raw_collapse() -> float:
	return _initial_raw_collapse


## Restores the campaign's starting raw collapse (for loading a saved game
## only; a running campaign never recalculates it).
func restore_initial_raw_collapse(value: float) -> void:
	_initial_raw_collapse = clampf(value, 0.0, 100.0)


## Global Collapse (0–100%), normalised against the campaign's start:
## 100 × (raw − initial raw) ÷ (100 − initial raw), within 0–100. A calm
## starting world is 0%; complete collapse is still 100%. This is the value
## shown to the player and the one endgame and victory thresholds use (e.g.
## 75% → the endgame phase, Step 344); it never ends the game by itself.
func get_global_collapse() -> float:
	return normalize_collapse(get_raw_global_collapse(), _initial_raw_collapse)


## The normalisation on its own (raw and starting raw collapse, 0–100).
static func normalize_collapse(raw: float, initial: float) -> float:
	if initial >= 100.0:
		return 100.0 if raw >= 100.0 else 0.0
	return clampf(100.0 * (raw - initial) / (100.0 - initial), 0.0, 100.0)


## Global crisis pressure (0–100): every country's Crisis Pressure averaged,
## weighted by its population weight (see GlobalStats). Calculated fresh from
## the current values each time.
func get_global_crisis_pressure() -> float:
	return GLOBAL_STATS.global_crisis_pressure(get_all())


func _announce_global_stability() -> void:
	var g := get_global_stability()
	if g != _last_global_stability:
		_last_global_stability = g
		global_stability_changed.emit(g)


## Recreates a CountryState for every map country and fills it with fictional
## starting attributes. Uses the config's seed unless `seed_override` is given.
func reset(seed_override: Variant = null) -> void:
	var config: Resource = GENERATOR.load_config()
	if seed_override != null:
		config = config.duplicate()
		config.world_seed = int(seed_override)
	world_seed = config.world_seed
	_states.clear()
	_ids = load_country_ids(REGIONS_PATH)
	_sectors = load_sector_list(SECTORS_PATH)
	_status_thresholds = load_status_thresholds(SECTORS_PATH)
	_effect_defs = load_status_effects(STATUS_EFFECTS_PATH)
	_meter_defs = load_world_meters(WORLD_METERS_PATH)
	_meters.clear()
	for m in _meter_defs:
		_meters[m.id] = 0.0
	var crisis_start: float = load_crisis_config().start_crisis_pressure
	_unregister_crisis_modifiers()
	load_crisis_stages(CRISIS_STAGES_PATH)
	for id in _ids:
		var s = COUNTRY_STATE.new(id)
		GENERATOR.generate(s, config)
		for sector in _sectors:
			var ss = SECTOR_STATE.new(sector.id)
			ss.health = sector.start_health
			ss.resilience = sector.start_resilience
			ss.status_thresholds = _status_thresholds
			s.add_sector(ss)
		_states[id] = s
		s.crisis_pressure = crisis_start
		s.stability_baseline = s.get(stability_attribute())
		s.crisis_stage = crisis_stage_for(crisis_start)
		# Derived: the old generated value is gone; it follows the sectors.
		s.infrastructure_health = get_infrastructure_health(id)
	_graph = CONNECTIVITY_GRAPH.build(_ids, world_seed)
	_register_all_crisis_modifiers()
	_initial_raw_collapse = get_raw_global_collapse()   # the campaign's starting point, captured once
	world_reset.emit()
	_announce_global_stability()


## The infrastructure sectors every country has: [{"id": StringName, "name":
## String, "start_health": float, "start_resilience": float,
## "recovery_per_tick": float, "adaptation_per_repeat": float,
## "adaptation_decay_per_tick": float, "infrastructure_weight": float}], in
## data/world/sectors.json order (copies).
func get_sector_list() -> Array:
	return _sectors.map(func(s): return s.duplicate())


## World average Health of one sector: every country's sector Health averaged,
## weighted by population weight (a plain average if all weights are 0).
## 0 if no country has that sector.
func get_sector_average(sector_id: StringName) -> float:
	var total := 0.0
	var weights := 0.0
	var plain := 0.0
	var n := 0
	for id in _ids:
		var c = _states[id]
		var s = c.get_sector(sector_id)
		if s == null:
			continue
		total += s.health * c.population_weight
		weights += c.population_weight
		plain += s.health
		n += 1
	if n == 0:
		return 0.0
	return total / weights if weights > 0.0 else plain / n


## Changes one sector's Health in one country by `amount` (kept within
## 0–100 by SectorState) and announces it with sector_changed. Returns the new
## Health, or -1 if the country or sector is unknown. The single entry point
## other systems (and debug tools) should use to change a sector's Health.
## Resilience: a negative amount is an incoming negative effect and is first
## weakened by the sector's resilience (SectorState.apply_resilience: −10 at
## resilience 20 lands as −8). Positive amounts are unchanged. Pass
## ignore_resilience = true to apply the exact amount (for tools and tests
## that need to set up a precise value).
func change_sector_health(country_id: String, sector_id: StringName, amount: float, ignore_resilience := false) -> float:
	var c = get_country(country_id)
	var s = c.get_sector(sector_id) if c else null
	if s == null:
		push_error("WorldState: can't change sector %s of %s" % [sector_id, country_id])
		return -1.0
	var before: float = s.health
	if amount < 0.0 and not ignore_resilience:
		amount *= get_incoming_damage_factor(country_id)
	s.health += amount if ignore_resilience else s.apply_resilience(amount)
	if s.health < before:
		_damaged[country_id] = true   # new damage: interrupts / delays regional recovery
	sector_changed.emit(country_id, sector_id, s.health)
	_sync_infrastructure(country_id)
	return s.health


## Hourly sector work, in a fixed order: status effects first, then recovery.
## Hourly sector work, in a fixed order: status effects change Health, then
## recovery (using the recovery modifiers of every effect still active this
## tick), then Adaptation fades on sectors left alone, then effects count down
## and the finished ones expire, then every country's Crisis Pressure moves
## toward its target. So an effect
## lasting N ticks acts on Health and on recovery for exactly N ticks.
func _on_sim_tick() -> void:
	update_meters()
	apply_world_pressure()
	apply_status_effect_ticks()
	recover_sectors()
	decay_adaptation()
	decay_stress()
	count_down_status_effects()
	count_down_country_statuses()
	update_crisis_pressure()


## Adaptation decay, run once per simulated hour after recovery: every sector
## left alone (no status effects active on it this tick) loses its sector's
## adaptation_decay_per_tick (data/world/sectors.json) from each of its
## Adaptation values, down to 0. The record that an effect was placed before
## stays, so placing it again still counts as a repeat. While any effect is
## active on a sector, its Adaptation doesn't fade; on the tick an effect
## expires it doesn't fade yet, from the next tick on it does.
func decay_adaptation() -> void:
	for sector in _sectors:
		var rate: float = sector.get("adaptation_decay_per_tick", 0.0)
		if rate <= 0.0:
			continue
		for id in _ids:
			var s = _states[id].get_sector(sector.id)
			if s == null or s.adaptation.is_empty() or not s.active_effects.is_empty():
				continue
			for e in s.adaptation.keys():
				s.set_adaptation(e, s.get_adaptation(e) - rate)


# --- Timed status effects ------------------------------------------------------
# Generic engine: what an effect does comes only from its definition in
# data/world/status_effects.json; there is no per-effect code. Effects live on
# a sector (SectorState.active_effects) and are counted in simulation ticks.

## Places a timed status effect on one sector of one country for its
## definition's duration_ticks, or for `duration_ticks` when given (above 0;
## e.g. an ability's own duration). If the sector already has that effect, its
## timer restarts instead (never two copies). Returns false (with an error) if
## the country, sector or effect is unknown.
## Adaptation: if this effect has been placed on this sector before (active
## or long expired), the sector's Adaptation to it rises by
## get_adaptation_gain() (the sector's adaptation_per_repeat, faster with the
## opposition's adaptation), up to 100; the first placement only records it
## at 0. The higher it is, the weaker that effect's harm on that sector
## (get_adaptation_penalty).
func apply_status_effect(country_id: String, sector_id: StringName, effect_id: StringName, duration_ticks: int = -1) -> bool:
	var c = get_country(country_id)
	var s = c.get_sector(sector_id) if c else null
	var def = _effect_defs.get(effect_id)
	if s == null or def == null:
		push_error("WorldState: can't apply status effect %s to %s of %s" % [effect_id, sector_id, country_id])
		return false
	# Adaptation: the first placement is only recorded; every repeat of the
	# same effect raises the sector's Adaptation to it.
	if s.has_seen_effect(effect_id):
		s.set_adaptation(effect_id, s.get_adaptation(effect_id) + get_adaptation_gain(sector_id))
	else:
		s.set_adaptation(effect_id, 0.0)
	var ticks: int = duration_ticks if duration_ticks > 0 else def.duration_ticks
	var existing = _find_effect(s, effect_id)
	if existing:
		existing.remaining_ticks = ticks
	else:
		s.active_effects.append(STATUS_EFFECT.new(effect_id, ticks))
	_refresh_effect_state(country_id, sector_id)
	status_effect_applied.emit(country_id, sector_id, effect_id)
	return true


## Removes a status effect from a sector before its time runs out. Returns
## false if the sector doesn't have it.
func remove_status_effect(country_id: String, sector_id: StringName, effect_id: StringName) -> bool:
	var c = get_country(country_id)
	var s = c.get_sector(sector_id) if c else null
	var e = _find_effect(s, effect_id) if s else null
	if e == null:
		return false
	s.active_effects.erase(e)
	_refresh_effect_state(country_id, sector_id)
	status_effect_ended.emit(country_id, sector_id, effect_id, false)
	return true


## Copies of the effects active on one sector ([] if none or unknown).
func get_active_effects(country_id: String, sector_id: StringName) -> Array:
	var c = get_country(country_id)
	var s = c.get_sector(sector_id) if c else null
	return s.active_effects.map(func(e): return e.copy()) if s else []


## The definition of a status effect ({"id", "name", "duration_ticks",
## "health_per_tick", "recovery_add", "recovery_percent"}, a copy), or {} if
## unknown.
func get_status_effect_definition(effect_id: StringName) -> Dictionary:
	return _effect_defs.get(effect_id, {}).duplicate()


## Ids of all defined status effects, in file order.
func get_status_effect_ids() -> Array:
	return _effect_defs.keys()


## One whole simulation tick of every active effect (without recovery in
## between): apply_status_effect_ticks() then count_down_status_effects().
func tick_status_effects() -> void:
	apply_status_effect_ticks()
	count_down_status_effects()


## How much a sector's Adaptation rises when an effect is placed on it again:
## its adaptation_per_repeat (data/world/sectors.json) × (1 + the opposition's
## adaptation / 100), e.g. 10 normally, 12 with Defensive Learning (+20).
func get_adaptation_gain(sector_id: StringName) -> float:
	var opp := get_node_or_null(^"/root/Opposition")
	var a: float = opp.get_adaptation() if opp and opp.get_state() else 0.0
	return _sector_value(sector_id, "adaptation_per_repeat") * (1.0 + a / 100.0)


## How much a sector's Adaptation to an effect weakens that effect's harm on
## it, in percent: Adaptation × adaptation_penalty_per_point, at most
## adaptation_max_penalty (data/world/sectors.json; 0.5 and 50: Adaptation 10
## → 5%, 100 → 50%).
func get_adaptation_penalty(country_id: String, sector_id: StringName, effect_id: StringName) -> float:
	var c = get_country(country_id)
	var s = c.get_sector(sector_id) if c else null
	if s == null:
		return 0.0
	return minf(_sector_value(sector_id, "adaptation_max_penalty"), s.get_adaptation(effect_id) * _sector_value(sector_id, "adaptation_penalty_per_point"))


## What placing an effect on a sector now would mean for Adaptation (for
## tooltips): {"now": Adaptation now, "after": after this placement, "penalty":
## the harm reduction in percent it would then have, "repeat": true if the
## sector has met it before}.
func preview_adaptation(country_id: String, sector_id: StringName, effect_id: StringName) -> Dictionary:
	var c = get_country(country_id)
	var s = c.get_sector(sector_id) if c else null
	if s == null:
		return {"now": 0.0, "after": 0.0, "penalty": 0.0, "repeat": false}
	var now: float = s.get_adaptation(effect_id)
	var rep: bool = s.has_seen_effect(effect_id)
	var after: float = minf(100.0, now + get_adaptation_gain(sector_id)) if rep else 0.0
	var pen := minf(_sector_value(sector_id, "adaptation_max_penalty"), after * _sector_value(sector_id, "adaptation_penalty_per_point"))
	return {"now": now, "after": after, "penalty": pen, "repeat": rep}


## First half of an effect tick, in a fixed order (countries, then sectors,
## then effects in the order placed): each active effect changes its sector's
## Health by health_per_tick (through change_sector_health, so harm is
## weakened by Resilience).
func apply_status_effect_ticks() -> void:
	for id in _ids:
		for sector in _sectors:
			var s = _states[id].get_sector(sector.id)
			if s == null or s.active_effects.is_empty():
				continue
			for e in s.active_effects.duplicate():
				var amount: float = _effect_defs.get(e.effect_id, {}).get("health_per_tick", 0.0)
				if amount < 0.0:
					amount *= 1.0 - get_adaptation_penalty(id, sector.id, e.effect_id) / 100.0   # the sector has adapted to it
				if amount != 0.0:
					change_sector_health(id, sector.id, amount)


## Second half of an effect tick, same order: each active effect counts down
## one tick; at 0 it is removed and status_effect_ended is emitted with
## expired = true. Effects placed during a tick start counting on the next one.
func count_down_status_effects() -> void:
	for id in _ids:
		for sector in _sectors:
			var s = _states[id].get_sector(sector.id)
			if s == null or s.active_effects.is_empty():
				continue
			for e in s.active_effects.duplicate():
				e.remaining_ticks -= 1
				if e.remaining_ticks <= 0:
					s.active_effects.erase(e)
					_refresh_effect_state(id, sector.id)
					status_effect_ended.emit(id, sector.id, e.effect_id, true)


## One value of a sector's entry in data/world/sectors.json (0 if unknown).
func _sector_value(sector_id: StringName, key: String) -> float:
	for sector in _sectors:
		if sector.id == sector_id:
			return sector.get(key, 0.0)
	return 0.0


func _find_effect(s, effect_id: StringName):
	for e in s.active_effects:
		if e.effect_id == effect_id:
			return e
	return null


## Reads status effect definitions from a JSON file {"effects": [{"id",
## "name", "duration_ticks", "health_per_tick", "recovery_add",
## "recovery_percent", "resilience_add", "disables", "suspends_recovery"}, ...]}:
## returns {id ->
## definition} in file order. duration_ticks is at least 1 (default 1);
## health_per_tick, recovery_add, recovery_percent and resilience_add default
## to 0, disables and suspends_recovery to false. Entries without an id, or repeating one, are
## skipped with an error.
static func load_status_effects(path: String) -> Dictionary:
	var out := {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("effects")) != TYPE_ARRAY:
		push_error("WorldState: cannot read status effects from %s" % path)
		return out
	for e in parsed.effects:
		var id := StringName(String(e.get("id", "")).strip_edges()) if typeof(e) == TYPE_DICTIONARY else &""
		if id == &"" or out.has(id):
			push_error("WorldState: status effect skipped (missing or repeated id) in %s" % path)
			continue
		out[id] = {"id": id, "name": String(e.get("name", String(id).capitalize())), "duration_ticks": maxi(1, int(e.get("duration_ticks", 1))), "health_per_tick": float(e.get("health_per_tick", 0.0)), "recovery_add": float(e.get("recovery_add", 0.0)), "recovery_percent": float(e.get("recovery_percent", 0.0)), "resilience_add": float(e.get("resilience_add", 0.0)), "disables": bool(e.get("disables", false)), "suspends_recovery": bool(e.get("suspends_recovery", false))}
	return out


## Sector recovery, run once per simulated hour (SimClock.sim_tick): every
## country's sectors below 100 Health regain their current recovery rate
## (get_recovery_rate: the sector's recovery_per_tick from
## data/world/sectors.json, changed by any active recovery modifiers), never
## going past 100. Each change goes through
## change_sector_health, so it is announced with sector_changed. Paused =
## no ticks = no recovery; the result depends only on the number of ticks.
## The world, country and influence factors are worked out once per hour /
## per country, and each country's combined infrastructure is synced once
## after all its sectors (the same values as one change_sector_health call per
## sector, without the repeated work).
func recover_sectors() -> void:
	var world_f := get_world_recovery_factor()
	var cfg: Resource = load_crisis_config()
	for id in _ids:
		var c = _states[id]
		var country_f := -1.0
		var infl_f := 1.0
		var changed := false
		for sector in _sectors:
			var s = c.get_sector(sector.id)
			if s == null or s.health >= SECTOR_STATE.MAX_VALUE:
				continue
			if country_f < 0.0:
				country_f = get_country_recovery_factor(id)
				infl_f = _influence_recovery_factor(c, cfg)
			var rate := _sector_recovery_rate(id, s, sector.recovery_per_tick, world_f, country_f, infl_f)
			if rate > 0.0:
				s.health += minf(rate, SECTOR_STATE.MAX_VALUE - s.health)
				sector_changed.emit(id, sector.id, s.health)
				changed = true
		if changed:
			_sync_infrastructure(id)


## Current recovery rate (Health per tick) of one sector in one country:
## its base recovery_per_tick (data/world/sectors.json) changed by the
## temporary recovery modifiers of its active status effects, combined like
## upgrade modifiers:
##   rate = (base + Σ recovery_add) × (1 + Σ recovery_percent / 100)
## times (1 − Stress/100), and never below 0 (a negative modifier can slow or
## stop recovery, never turn it into damage). 0 while the sector is disabled
## or an effect suspends its recovery (e.g. Stasis). The AI's influence over
## the country slows it too (get_influence_recovery_factor). Negative modifiers are incoming negative effects, so
## each is first weakened by the sector's Resilience (−50% at Resilience 20
## counts as −40%); positive ones count in full. 0 if unknown.
func get_recovery_rate(country_id: String, sector_id: StringName) -> float:
	var c = get_country(country_id)
	var s = c.get_sector(sector_id) if c else null
	if s == null:
		return 0.0
	var base := 0.0
	for sector in _sectors:
		if sector.id == sector_id:
			base = sector.recovery_per_tick
	return _sector_recovery_rate(country_id, s, base, get_world_recovery_factor(), get_country_recovery_factor(country_id), get_influence_recovery_factor(country_id))


## get_recovery_rate with the world, country and influence factors given.
func _sector_recovery_rate(country_id: String, s, base: float, world_f: float, country_f: float, infl_f: float) -> float:
	var sector_id: StringName = s.sector_id
	var add := 0.0
	var percent := 0.0
	for e in s.active_effects:
		var def: Dictionary = _effect_defs.get(e.effect_id, {})
		# Suspension (e.g. Stasis) is absolute by design: no recovery at all.
		if def.get("suspends_recovery", false):
			return 0.0
		# a recovery penalty is harm too: weakened by the sector's Adaptation to it
		var adapt := 1.0 - get_adaptation_penalty(country_id, sector_id, e.effect_id) / 100.0
		var ra: float = def.get("recovery_add", 0.0)
		var rp: float = def.get("recovery_percent", 0.0)
		add += s.apply_resilience(ra * adapt if ra < 0.0 else ra)
		percent += s.apply_resilience(rp * adapt if rp < 0.0 else rp)
	if s.disabled:
		return 0.0   # a disabled sector doesn't recover
	# Stress slows recovery: × (1 − Stress/100).
	# World events (Deadlock, Cascade Failure…) scale every sector's recovery.
	return maxf(0.0, (base + add) * maxf(0.0, 1.0 + percent / 100.0) * (1.0 - s.stress / SECTOR_STATE.MAX_VALUE) * world_f * country_f * infl_f)


## The country's own recovery multiplier: the per-country "country_recovery"
## statistic (×1 normally; Unstable or worse crisis stage −25%), never below 0.
func get_country_recovery_factor(country_id: String) -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	return maxf(0.0, mods.get_value_for("country_recovery", country_id, 1.0)) if mods else 1.0


## The world-wide sector recovery multiplier: the "world_recovery" modifier (1 =
## normal; Deadlock ×0.5; Global Standstill ×0; Emergency Reserves +15%)
## times the opposition's recovery factor (its recovery efficiency ÷ 50: ×1
## at the start, ×1.2 with Restoration Initiative) times the general recovery
## multiplier (Global Recovery Protocol ×1.2). Never below 0.
func get_world_recovery_factor() -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	var opp := get_node_or_null(^"/root/Opposition")
	var f: float = maxf(0.0, mods.get_value("world_recovery", 1.0)) if mods else 1.0
	return f * (maxf(0.0, opp.get_recovery_factor()) if opp and opp.get_state() else 1.0) * get_general_recovery_factor()


## The world's general recovery multiplier: the "general_recovery" statistic
## (×1 normally; ×1.2 with Global Recovery Protocol). Applied once per
## recovery calculation: sector recovery now (inside
## get_world_recovery_factor), and Phase 14's world stability recovery when it
## exists (pending, data/rules/pending_dependencies.json). Never applied to
## the player's resource regeneration or AI Integrity recovery. World
## stability recovery (Step 277, get_stability_recovery) applies it once too.
func get_general_recovery_factor() -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	return maxf(0.0, mods.get_value("general_recovery", 1.0)) if mods else 1.0


## A country attribute as it counts now: its stored value combined with every
## modifier on the statistic of the same name (e.g. "offline_resilience" +15
## from Analog Continuity), within the statistic's limits (0–100). Attributes
## without a registered statistic are returned as stored.
func get_effective_attribute(country_id: String, attribute: StringName) -> float:
	var c = get_country(country_id)
	if c == null:
		return 0.0
	var base: float = c.get(attribute)
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods == null or mods.registry == null or not mods.registry.has_stat(String(attribute)):
		return base
	return mods.get_value_for(String(attribute), country_id, base)


# --- World pressure and meters ---------------------------------------------------

## A world-level value: `base` combined with the active modifiers for
## `target` (abilities' timed effects and world events, via the Modifiers
## global), plus each world meter's per-point contribution (meter value ×
## per_point[target]). E.g. "stability_drain", "sector_decay",
## "exposure_per_hour".
func get_world_value(target: String, base: float = 0.0) -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	var v: float = mods.get_value(target, base) if mods else base
	for m in _meter_defs:
		v += _meters.get(m.id, 0.0) * float(m.per_point.get(target, 0.0))
	return v


## One simulated hour of world-wide pressure, run first on every tick:
## "stability_drain" lowers every country's stability (the attribute global
## stability is averaged from), so global instability rises; "sector_decay"
## lowers every sector's Health in every country, weakened by each sector's
## Resilience like any negative effect. Both come from abilities, world events
## and meters (see get_world_value); nothing happens while they are 0.
func apply_world_pressure() -> void:
	var drain := get_world_value("stability_drain", 0.0)
	var mods := get_node_or_null(^"/root/Modifiers")
	var crisis_cfg: Resource = load_crisis_config()   # once per hour, not once per country
	for id in _ids:
		# world-wide drain + the country's own regional drain (Systemic crisis),
		# added up first: the stability-loss multiplier is applied once
		var regional: float = maxf(0.0, mods.get_value_for("regional_stability_drain", id, 0.0)) if mods else 0.0
		var sustained := get_sustained_crisis_loss(id, crisis_cfg)
		if drain + regional + sustained > 0.0:
			apply_stability_loss(id, drain + regional + sustained)
		var regain := get_stability_recovery(id, crisis_cfg)
		if regain > 0.0:
			change_attribute(id, stability_attribute(), regain)   # a gain: the stability-loss multiplier never touches it
	apply_influence_erosion(crisis_cfg)
	var decay := get_world_value("sector_decay", 0.0)
	if decay > 0.0:
		for id in _ids:
			for sector in _sectors:
				change_sector_health(id, sector.id, -decay)


## Influence erosion (crisis_config, option A): Health each sector of the
## country loses this hour from the AI's influence over it (before Resilience):
## influence_erosion_per_hour_at_full × (influence − threshold) ÷
## (100 − threshold), 0 at or below the threshold.
func get_influence_erosion(country_id: String, crisis_cfg: Resource = null) -> float:
	var cfg: Resource = crisis_cfg if crisis_cfg else load_crisis_config()
	var c = get_country(country_id)
	if c == null or cfg == null:
		return 0.0
	var t: float = cfg.influence_erosion_threshold
	if c.ai_influence <= t or t >= 100.0:
		return 0.0
	return cfg.influence_erosion_per_hour_at_full * (c.ai_influence - t) / (100.0 - t)


## Hourly influence erosion: every sector of every country above the
## threshold loses get_influence_erosion through change_sector_health (so
## Resilience and the incoming-damage factor apply, and it counts as new
## damage). Countries at or below the threshold are untouched.
func apply_influence_erosion(crisis_cfg: Resource = null) -> void:
	var cfg: Resource = crisis_cfg if crisis_cfg else load_crisis_config()
	for id in _ids:
		var e := get_influence_erosion(id, cfg)
		if e <= 0.0:
			continue
		# the same steps as change_sector_health(id, sector, −e), with the
		# incoming-damage factor read and the infrastructure synced once per country
		var dmg := get_incoming_damage_factor(id)
		var c = _states[id]
		var changed := false
		for sector in _sectors:
			var s = c.get_sector(sector.id)
			if s == null or s.health <= 0.0:
				continue
			var before: float = s.health
			s.health += s.apply_resilience(-minf(e, s.health) * dmg)
			if s.health < before:
				_damaged[id] = true
				changed = true
			sector_changed.emit(id, sector.id, s.health)
		if changed:
			_sync_infrastructure(id)


## Influence recovery slowdown (crisis_config, option B): the multiplier on a
## country's sector recovery from the AI's influence over it,
## 1 − influence_recovery_slowdown × influence ÷ 100, within 0–1.
func get_influence_recovery_factor(country_id: String) -> float:
	return _influence_recovery_factor(get_country(country_id), load_crisis_config())


func _influence_recovery_factor(c, cfg: Resource) -> float:
	if c == null or cfg == null:
		return 1.0
	return clampf(1.0 - cfg.influence_recovery_slowdown * c.ai_influence / 100.0, 0.0, 1.0)


## The multiplier on all stability loss: the "stability_loss" statistic (×1
## normally; ×0.8 with Distributed Governance), never below 0.
func get_stability_loss_factor() -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	return maxf(0.0, mods.get_value("stability_loss", 1.0)) if mods else 1.0


## Lowers a country's stability by `total_loss`, the TOTAL loss for this hour
## from every source already added up, after applying the stability-loss
## multiplier exactly once. Every system that lowers stability must go
## through here (and add its sources up first), so the multiplier is never
## applied twice; stability gains never go through here and are never
## reduced. Returns the loss actually applied.
func apply_stability_loss(country_id: String, total_loss: float) -> float:
	if total_loss <= 0.0:
		return 0.0
	var loss := total_loss * get_stability_loss_factor()
	var attr: StringName = stability_attribute()
	change_attribute(country_id, attr, -loss)
	return loss


## Moves every world meter for one simulated hour: + its growth_target
## modifier (e.g. Brinkmanship's crisis_growth) − its decay_per_hour.
func update_meters() -> void:
	var mods := get_node_or_null(^"/root/Modifiers")
	for m in _meter_defs:
		var growth: float = mods.get_value(m.growth_target, 0.0) if mods and m.growth_target != "" else 0.0
		var delta: float = growth - m.decay_per_hour
		if delta != 0.0 and not (delta < 0.0 and _meters[m.id] <= 0.0):
			change_meter(m.id, delta)


## Changes a world meter by `amount` (kept within 0–100) and returns the new
## value (-1 if unknown). Reaching or passing one of its thresholds on the
## way up reports it (meter_threshold_crossed), lowest first.
func change_meter(meter_id: String, amount: float) -> float:
	if not _meters.has(meter_id):
		return -1.0
	var before: float = _meters[meter_id]
	var after := clampf(before + amount, 0.0, 100.0)
	if after == before:
		return after
	_meters[meter_id] = after
	meter_changed.emit(meter_id, after)
	var def := get_meter_definition(meter_id)
	for th in def.thresholds:
		if before < th.at and after >= th.at:
			meter_threshold_crossed.emit(meter_id, th.at, th.text, th.world_event)
	return after


## A world meter's value (0–100; 0 if unknown).
func get_meter(meter_id: String) -> float:
	return _meters.get(meter_id, 0.0)


## Ids of every world meter, in file order.
func get_meter_ids() -> Array:
	return _meter_defs.map(func(m): return m.id)


## A world meter's definition (a copy), or {}.
func get_meter_definition(meter_id: String) -> Dictionary:
	for m in _meter_defs:
		if m.id == meter_id:
			return m.duplicate(true)
	return {}


## Reads the world meter definitions (see data/world/world_meters.json).
static func load_world_meters(path: String) -> Array:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("meters")) != TYPE_ARRAY:
		return []
	var out := []
	for m in parsed.meters:
		if typeof(m) != TYPE_DICTIONARY or String(m.get("id", "")) == "":
			continue
		var ths := []
		for th in m.get("thresholds", []):
			ths.append({"at": float(th.get("at", 100)), "text": String(th.get("text", "")), "world_event": String(th.get("world_event", ""))})
		ths.sort_custom(func(a, b): return a.at < b.at)
		out.append({"id": String(m.id), "name": String(m.get("name", m.id)), "decay_per_hour": maxf(0.0, float(m.get("decay_per_hour", 0.0))),
			"growth_target": String(m.get("growth_target", "")), "per_point": m.get("per_point", {}), "thresholds": ths})
	return out


## The status thresholds every sector uses: [{"status": StringName, "name":
## String, "min_health": float}], highest min_health first (copies).
func get_status_thresholds() -> Array:
	return _status_thresholds.map(func(t): return t.duplicate())


## Reads the status thresholds from a sectors file's "status_thresholds" list
## [{"status", "name", "min_health"}], sorted highest min_health first.
## Entries without a status, or repeating one, are skipped with an error.
## Falls back to SectorState's defaults (75 / 50 / 25) if the list is missing
## or empty.
static func load_status_thresholds(path: String) -> Array:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	var list = parsed.get("status_thresholds") if typeof(parsed) == TYPE_DICTIONARY else null
	var out := []
	var seen := {}
	if typeof(list) == TYPE_ARRAY:
		for e in list:
			var st := StringName(String(e.get("status", "")).strip_edges()) if typeof(e) == TYPE_DICTIONARY else &""
			if st == &"" or seen.has(st):
				push_error("WorldState: status threshold skipped (missing or repeated status) in %s" % path)
				continue
			seen[st] = true
			out.append({"status": st, "name": String(e.get("name", String(st).capitalize())), "min_health": clampf(float(e.get("min_health", 0.0)), 0.0, 100.0)})
	if out.is_empty():
		return SECTOR_STATE.DEFAULT_STATUS_THRESHOLDS.duplicate(true)
	out.sort_custom(func(x, y): return x.min_health > y.min_health)
	return out


## General infrastructure health of one country (0–100): the weighted
## average of all its sectors' Health (a disabled sector counts as 0), each
## counting by its sector's
## infrastructure_weight (data/world/sectors.json):
##   Σ (weight × Health) / Σ weight
## A plain average if every weight is 0; -1 if the country is unknown.
## Calculated fresh from the current values each time, so it is always up to
## date.
func get_infrastructure_health(country_id: String) -> float:
	var c = get_country(country_id)
	if c == null:
		return -1.0
	var total := 0.0
	var weights := 0.0
	var plain := 0.0
	var n := 0
	for sector in _sectors:
		var s = c.get_sector(sector.id)
		if s == null:
			continue
		var w: float = sector.get("infrastructure_weight", 1.0)
		var h: float = 0.0 if s.disabled else s.health   # a disabled sector provides nothing
		total += h * w
		weights += w
		plain += h
		n += 1
	if n == 0:
		return 0.0
	return total / weights if weights > 0.0 else plain / n


## Changes one sector's fictional Stress (0–100). A rise is an incoming
## negative effect, so it is first weakened by the sector's effective
## Resilience (unless ignore_resilience, for tools and tests); a fall is
## applied in full. Announced with sector_changed. Returns the new Stress, or
## -1 if the country or sector is unknown.
func change_sector_stress(country_id: String, sector_id: StringName, amount: float, ignore_resilience := false) -> float:
	var c = get_country(country_id)
	var s = c.get_sector(sector_id) if c else null
	if s == null:
		return -1.0
	s.stress += amount if ignore_resilience or amount < 0.0 else -s.apply_resilience(-amount)
	sector_changed.emit(country_id, sector_id, s.health)
	return s.stress


## Stress fades each simulated hour by the sector's stress_decay_per_tick
## (data/world/sectors.json), down to 0.
func decay_stress() -> void:
	for sector in _sectors:
		var rate: float = sector.get("stress_decay_per_tick", 0.0)
		if rate <= 0.0:
			continue
		for id in _ids:
			var s = _states[id].get_sector(sector.id)
			if s and s.stress > 0.0:
				s.stress -= rate


## Re-works out a sector's effect-driven values from its active status
## effects: resilience_bonus (sum of resilience_add) and disabled (any effect
## with disables). Called whenever effects are placed, removed or expire.
func _refresh_effect_state(country_id: String, sector_id: StringName) -> void:
	var c = get_country(country_id)
	var s = c.get_sector(sector_id) if c else null
	if s == null:
		return
	var bonus := 0.0
	var off := false
	for e in s.active_effects:
		var def: Dictionary = _effect_defs.get(e.effect_id, {})
		bonus += def.get("resilience_add", 0.0)
		off = off or def.get("disables", false)
	s.resilience_bonus = bonus
	s.disabled = off
	_sync_infrastructure(country_id)


## Keeps a country's derived infrastructure_health attribute equal to its
## general infrastructure health (get_infrastructure_health), announcing a
## change with country_changed like any attribute change.
func _sync_infrastructure(country_id: String) -> void:
	var c = get_country(country_id)
	if c == null:
		return
	var v := get_infrastructure_health(country_id)
	if c.infrastructure_health != v:
		c.infrastructure_health = v
		country_changed.emit(country_id, &"infrastructure_health", c.infrastructure_health)


## Display name of a sector id ("" if unknown).
func get_sector_name(sector_id: StringName) -> String:
	for s in _sectors:
		if s.id == sector_id:
			return s.name
	return ""


## Reads the sector list from a JSON file {"sectors": [{"id", "name",
## "start_health", "start_resilience", "recovery_per_tick",
## "adaptation_per_repeat", "adaptation_decay_per_tick", "infrastructure_weight"},
## ...]} (start_health and infrastructure_weight default to 100 and 1, the
## others to 0 if missing; a negative weight counts as 0; negative recovery, adaptation
## or decay counts as 0; resilience is
## kept to 0–100).
## Entries without an id, or repeating one, are skipped with an error.
static func load_sector_list(path: String) -> Array:
	var out := []
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("sectors")) != TYPE_ARRAY:
		push_error("WorldState: cannot read sectors from %s" % path)
		return out
	var seen := {}
	for e in parsed.sectors:
		var id := StringName(String(e.get("id", "")).strip_edges()) if typeof(e) == TYPE_DICTIONARY else &""
		if id == &"" or seen.has(id):
			push_error("WorldState: sector entry skipped (missing or repeated id) in %s" % path)
			continue
		seen[id] = true
		out.append({"id": id, "name": String(e.get("name", String(id).capitalize())), "start_health": float(e.get("start_health", 100.0)), "start_resilience": clampf(float(e.get("start_resilience", 0.0)), 0.0, 100.0), "recovery_per_tick": maxf(0.0, float(e.get("recovery_per_tick", 0.0))), "adaptation_per_repeat": maxf(0.0, float(e.get("adaptation_per_repeat", 0.0))), "adaptation_decay_per_tick": maxf(0.0, float(e.get("adaptation_decay_per_tick", 0.0))), "adaptation_penalty_per_point": maxf(0.0, float(e.get("adaptation_penalty_per_point", 0.0))), "adaptation_max_penalty": clampf(float(e.get("adaptation_max_penalty", 0.0)), 0.0, 100.0), "infrastructure_weight": maxf(0.0, float(e.get("infrastructure_weight", 1.0))), "stress_decay_per_tick": maxf(0.0, float(e.get("stress_decay_per_tick", 0.0)))})
	return out


## The abstract connectivity graph between countries (a ConnectivityGraph).
## Rebuilt by reset(), with weights from the world seed.
func get_connectivity() -> RefCounted:
	return _graph


## Changes one attribute of one country by `amount` (clamped to 0–100) and
## announces it with country_changed. Returns the new value, or -1 if the
## country or attribute is unknown, or the attribute is derived (e.g.
## infrastructure_health, which follows the sectors). This is the single entry point other
## systems (and debug tools) should use to change a country.
func change_attribute(country_id: String, attribute: StringName, amount: float) -> float:
	var s = get_country(country_id)
	if s == null or not COUNTRY_STATE.is_attribute(attribute):
		push_error("WorldState: can't change %s.%s" % [country_id, attribute])
		return -1.0
	if COUNTRY_STATE.DERIVED_ATTRIBUTES.has(attribute):
		push_error("WorldState: %s is worked out from the sectors; change a sector instead" % attribute)
		return -1.0
	if attribute == &"ai_influence" and amount < 0.0:
		amount = maxf(amount, get_influence_floor(s.ai_influence) - s.ai_influence)
	var v: float = s.change_value(attribute, amount)
	# Full-influence rule: AI influence raised to full_influence_snap (99.95 by
	# default, config/player_config.tres) or more counts as exactly 100.
	if attribute == &"ai_influence" and amount > 0.0 and v < COUNTRY_STATE.MAX_VALUE and v >= _full_influence_snap():
		s.set_value(attribute, COUNTRY_STATE.MAX_VALUE)
		v = COUNTRY_STATE.MAX_VALUE
	country_changed.emit(country_id, attribute, v)
	_announce_global_stability()
	return v


## Minimum retained influence (Phase 21 audit, "min_influence": Synthetic
## Ubiquity +5, through the modifier manager): influence the AI already has
## in a country never falls below this foothold (or below its current value
## if that is lower: the floor never raises influence). 0 = no floor.
func get_influence_floor(current: float) -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	var m: float = maxf(0.0, mods.get_value("min_influence", 0.0)) if mods else 0.0
	return minf(current, m)


static func _full_influence_snap() -> float:
	var path := "res://config/player_config.tres"
	return load(path).full_influence_snap if ResourceLoader.exists(path) else 99.95


## A single number summarising every country's attributes. Two worlds with the
## same checksum are (for practical purposes) identical; handy for checking
## that the same seed gives the same world.
func checksum() -> int:
	var parts := PackedStringArray()
	for id in _ids:
		var s = _states[id]
		for a in COUNTRY_STATE.ATTRIBUTES:
			parts.append("%s.%s=%.3f" % [id, a, s.get(a)])
	return ";".join(parts).hash()


## Reads the map country ids from a regions file, in file order. Duplicates
## and blank ids are skipped with an error.
static func load_country_ids(path: String) -> PackedStringArray:
	var ids := PackedStringArray()
	if not FileAccess.file_exists(path):
		push_error("WorldState: cannot open %s" % path)
		return ids
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("regions"):
		push_error("WorldState: %s is not a valid regions file" % path)
		return ids
	for r in parsed.regions:
		var id := String(r.get("id", ""))
		if id.is_empty() or ids.has(id):
			push_error("WorldState: blank or duplicate map country id '%s'" % id)
			continue
		ids.append(id)
	return ids


## The country's combined sector condition (0–100): its infrastructure health,
## the weighted average of its sectors' Health (infrastructure_weight in
## data/world/sectors.json; a disabled sector counts as 0). -1 if unknown.
func get_sector_condition(country_id: String) -> float:
	return get_infrastructure_health(country_id)


## The target Crisis Pressure the country's sectors point to (0–100): the
## missing combined sector condition × sector_pressure_scale
## (config/crisis_config.tres), i.e. (100 − condition) × scale, within 0–100.
## Sectors at full Health → 0. Only a calculation: it doesn't change the
## country's Crisis Pressure. 0 if the country is unknown.
func get_base_target_crisis_pressure(country_id: String) -> float:
	var condition := get_sector_condition(country_id)
	if condition < 0.0:
		return 0.0
	var scale: float = maxf(0.0, load_crisis_config().sector_pressure_scale)
	return clampf((100.0 - condition) * scale, 0.0, 100.0)


## The effective target Crisis Pressure (Step 312): the sectors' base target
## (get_base_target_crisis_pressure) combined with the country's
## "crisis_pressure_target" modifiers (e.g. Market Panic +10) through the
## central modifier manager, within 0–100. A derived value, never stored:
## update_crisis_pressure moves the real pressure toward it gradually.
func get_target_crisis_pressure(country_id: String) -> float:
	var base := get_base_target_crisis_pressure(country_id)
	if not has_country(country_id):
		return base
	var mods := get_node_or_null(^"/root/Modifiers")
	return clampf(mods.get_value_for("crisis_pressure_target", country_id, base) if mods else base, 0.0, 100.0)


## One simulated hour of Crisis Pressure, the last sector work of the tick
## (so it sees this hour's sector condition): every country's pressure moves
## toward its target (get_target_crisis_pressure) by at most
## pressure_rise_per_hour up or pressure_fall_per_hour down
## (config/crisis_config.tres), stopping exactly at the target. It builds and
## recedes gradually and never jumps. Only simulated hours count.
func update_crisis_pressure() -> void:
	var cfg: Resource = load_crisis_config()
	var up: float = maxf(0.0, cfg.pressure_rise_per_hour)
	var down: float = maxf(0.0, cfg.pressure_fall_per_hour)
	var changed := []
	var became_permanent := []
	var perm_hours: int = maxi(1, cfg.permanent_collapse_hours)
	var mods_p := get_node_or_null(^"/root/Modifiers")
	for id in _ids:
		var c = _states[id]
		var target := get_target_crisis_pressure(id)
		# crisis_pressure_fall: per-country fall rate (e.g. +100% while Recovering)
		var fall: float = maxf(0.0, mods_p.get_value_for("crisis_pressure_fall", id, down)) if mods_p else down
		c.crisis_pressure = c.crisis_pressure + clampf(target - c.crisis_pressure, -fall, up)
		c.crisis_hours = c.crisis_hours + 1 if c.crisis_pressure >= maxf(0.0, cfg.stability_loss_threshold) else 0
		var new_stage := crisis_stage_for(c.crisis_pressure)
		if new_stage != c.crisis_stage:
			changed.append([id, c.crisis_stage, new_stage])
			c.crisis_stage = new_stage
			_register_country_crisis_modifiers(id)
		# Permanent collapse: hours in a row spent Collapsed; leaving resets it.
		c.collapse_hours = c.collapse_hours + 1 if is_collapse_stage(c.crisis_stage) else 0
		if not c.permanently_collapsed and c.collapse_hours >= perm_hours:
			c.permanently_collapsed = true
			became_permanent.append(id)
	for id in became_permanent:
		_post_crisis("%s has collapsed permanently (Collapsed for %d hours)." % [_country_label(id), _states[id].collapse_hours])
		country_permanently_collapsed.emit(id)
	_update_recovery(cfg)
	if changed.is_empty():
		return
	_register_share_modifiers()
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods:
		mods.refresh("Regional crisis stages")
	for ch in changed:
		crisis_stage_changed.emit(ch[0], ch[1], ch[2])
		var was: bool = is_collapse_stage(ch[1])
		var now: bool = is_collapse_stage(ch[2])
		if now and not was:
			_post_crisis("%s has collapsed (Crisis Pressure %d)." % [_country_label(ch[0]), int(_states[ch[0]].crisis_pressure)])
			country_collapsed.emit(ch[0])
		elif was and not now:
			_post_crisis("%s is no longer collapsed (Crisis Pressure %d)." % [_country_label(ch[0]), int(_states[ch[0]].crisis_pressure)])
			country_collapse_ended.emit(ch[0])
		elif cfg.notify_stage_changes:
			_post_crisis(stage_change_text(ch[0], ch[1], ch[2]))


## The terminal line for a crisis stage change other than entering or leaving
## Collapsed (those have their own), one line per change:
## rising  "Ruritania has entered Emergency (Crisis Pressure 60), up from Unstable."
## falling "Ruritania has left Emergency and is now Unstable (Crisis Pressure 59)."
func stage_change_text(country_id: String, old_stage: int, new_stage: int) -> String:
	var p := int(_states[country_id].crisis_pressure) if _states.has(country_id) else 0
	if new_stage > old_stage:
		return "%s has entered %s (Crisis Pressure %d), up from %s." % [_country_label(country_id), get_crisis_stage_name(new_stage), p, get_crisis_stage_name(old_stage)]
	return "%s has left %s and is now %s (Crisis Pressure %d)." % [_country_label(country_id), get_crisis_stage_name(old_stage), get_crisis_stage_name(new_stage), p]


## Stability the country loses this hour from sustained crisis (before the
## stability-loss multiplier): 0 until its Crisis Pressure has stayed at or
## above stability_loss_threshold for stability_loss_sustain_hours hours in a
## row; then stability_loss_per_hour_at_max × (pressure − threshold) ÷
## (100 − threshold) (config/crisis_config.tres).
func get_sustained_crisis_loss(country_id: String, cfg: Resource = null) -> float:
	var c = get_country(country_id)
	if c == null:
		return 0.0
	if cfg == null:
		cfg = load_crisis_config()
	var th: float = clampf(cfg.stability_loss_threshold, 0.0, 99.9)
	if c.crisis_hours < maxi(0, cfg.stability_loss_sustain_hours) or c.crisis_pressure < th:
		return 0.0
	return maxf(0.0, cfg.stability_loss_per_hour_at_max) * (c.crisis_pressure - th) / (100.0 - th)


## The country attribute global stability averages (social_stability, from
## config/global_stats_config.tres), read once and remembered: it is used
## for every country every hour.
var _stability_attr: StringName = &""


func stability_attribute() -> StringName:
	if _stability_attr == &"":
		_stability_attr = load(GLOBAL_STATS.CONFIG_PATH).stability_attribute
	return _stability_attr


## Stability the country regains this hour (after this hour's losses): while
## its Crisis Pressure is below stability_recovery_threshold and its stability
## is below its starting stability, stability_recovery_per_hour × (threshold −
## pressure) ÷ threshold × the general recovery multiplier (applied once),
## never past its starting stability. 0 otherwise.
func get_stability_recovery(country_id: String, cfg: Resource = null) -> float:
	var c = get_country(country_id)
	if c == null:
		return 0.0
	if cfg == null:
		cfg = load_crisis_config()
	var th: float = maxf(0.0, cfg.stability_recovery_threshold)
	var current: float = c.get(stability_attribute())
	if th <= 0.0 or c.crisis_pressure >= th or current >= c.stability_baseline:
		return 0.0
	var amount: float = maxf(0.0, cfg.stability_recovery_per_hour) * (th - c.crisis_pressure) / th * get_general_recovery_factor()
	return minf(amount, c.stability_baseline - current)


# --- Regional crisis stages ---------------------------------------------------------

## Loads the crisis stages from `path`. Thresholds must start at 0 and rise;
## problems are reported. Returns the number of stages.
func load_crisis_stages(path: String) -> int:
	_crisis_problems.clear()
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("stages")) != TYPE_ARRAY:
		_crisis_problems.append("cannot read \"stages\" from %s" % path)
		return _crisis_stages.size()
	return load_crisis_stage_entries(parsed.stages)


## Replaces the crisis stages with these (the file's "stages" shape).
func load_crisis_stage_entries(entries: Array) -> int:
	_crisis_problems.clear()
	var list := []
	var last := -1.0
	for i in entries.size():
		var e = entries[i]
		if typeof(e) != TYPE_DICTIONARY or not e.has("min_pressure") or String(e.get("name", "")) == "":
			_crisis_problems.append("stage %d: needs a name and a min_pressure" % i)
			continue
		var th := float(e.min_pressure)
		if (i == 0 and th != 0.0) or (i > 0 and th <= last) or th > 100.0:
			_crisis_problems.append("stage %d: min_pressure %s must start at 0 and rise" % [i, th])
		last = th
		list.append({"stage": i, "id": String(e.get("id", "stage_%d" % i)), "name": String(e.name), "min_pressure": th, "description": String(e.get("description", "")),
			"modifiers": e.get("modifiers", []).duplicate(true), "share_modifiers": e.get("share_modifiers", []).duplicate(true), "collapse": bool(e.get("collapse", false))})
	if _crisis_problems.is_empty():
		_crisis_stages = list
	return _crisis_stages.size()


func get_crisis_stages() -> Array:
	return _crisis_stages.duplicate(true)


func get_crisis_stage_problems() -> PackedStringArray:
	return _crisis_problems.duplicate()


## The stage a Crisis Pressure gives: the highest whose min_pressure it has
## reached.
func crisis_stage_for(pressure: float) -> int:
	var s := 0
	for st in _crisis_stages:
		if pressure >= st.min_pressure:
			s = st.stage
	return s


func get_crisis_stage_name(stage: int) -> String:
	return _crisis_stages[stage].name if stage >= 0 and stage < _crisis_stages.size() else ""


## True if this stage is the (temporary) Collapsed state.
func is_collapse_stage(stage: int) -> bool:
	return stage >= 0 and stage < _crisis_stages.size() and _crisis_stages[stage].collapse


## True if the country is in the Collapsed state now.
## True once the country has been considered permanently collapsed (it stayed
## Collapsed for permanent_collapse_hours in a row). Distinct from is_collapsed(),
## the temporary Collapsed stage. What permanent collapse changes is not built
## yet (pending_dependencies.json).
func is_permanently_collapsed(country_id: String) -> bool:
	var c = get_country(country_id)
	return c != null and c.permanently_collapsed


## Simulated hours in a row the country has been Collapsed (0 if it isn't).
func get_collapse_hours(country_id: String) -> int:
	var c = get_country(country_id)
	return c.collapse_hours if c != null else 0


## Hours of continued collapse left before the country becomes permanently
## collapsed: 0 once it is, -1 if it isn't Collapsed now.
func get_hours_to_permanent_collapse(country_id: String) -> int:
	var c = get_country(country_id)
	if c == null:
		return -1
	if c.permanently_collapsed:
		return 0
	if not is_collapse_stage(c.crisis_stage):
		return -1
	return maxi(0, maxi(1, load_crisis_config().permanent_collapse_hours) - c.collapse_hours)


## One simulated hour of regional recovery (end of update_crisis_pressure):
## counts hours without new sector damage, ends Recovering when the country has
## recovered (pressure below recovery_end_pressure), took new damage or
## collapsed permanently, and starts it for eligible countries.
func _update_recovery(cfg: Resource) -> void:
	var changed := false
	for id in _ids:
		var c = _states[id]
		var hit: bool = _damaged.has(id)
		c.quiet_hours = 0 if hit else c.quiet_hours + 1
		if c.recovering:
			var reason := ""
			if c.permanently_collapsed:
				reason = "permanent"
			elif hit:
				reason = "damage"
			elif c.crisis_pressure < cfg.recovery_end_pressure:
				reason = "recovered"
			if reason != "":
				_end_recovery(id, reason)
				changed = true
		elif is_recovery_eligible(id, cfg):
			_start_recovery(id, cfg)
			changed = true
	_damaged.clear()
	var mods := get_node_or_null(^"/root/Modifiers")
	if changed and mods:
		mods.refresh("Regional recovery")


## Eligible to begin Recovering: temporarily Collapsed (never permanently), not
## already Recovering, and recovery_quiet_hours without new sector damage.
func is_recovery_eligible(country_id: String, cfg: Resource = null) -> bool:
	var c = get_country(country_id)
	if c == null or c.recovering or c.permanently_collapsed or not is_collapse_stage(c.crisis_stage):
		return false
	if cfg == null:
		cfg = load_crisis_config()
	return c.quiet_hours >= maxi(1, cfg.recovery_quiet_hours)


func is_recovering(country_id: String) -> bool:
	var c = get_country(country_id)
	return c != null and c.recovering


## Hours without new sector damage (0 right after damage).
func get_quiet_hours(country_id: String) -> int:
	var c = get_country(country_id)
	return c.quiet_hours if c != null else 0


## The Recovering modifiers (per country, from config/crisis_config.tres):
## [{target, operation, value}].
func get_recovery_modifier_list(cfg: Resource = null) -> Array:
	if cfg == null:
		cfg = load_crisis_config()
	return [
		{"target": &"country_recovery", "operation": &"percent", "value": maxf(0.0, cfg.recovery_sector_bonus)},
		{"target": &"crisis_pressure_fall", "operation": &"percent", "value": maxf(0.0, cfg.recovery_pressure_fall_bonus)},
	]


func _start_recovery(country_id: String, cfg: Resource) -> void:
	_states[country_id].recovering = true
	_register_recovery_modifiers(country_id, cfg)
	_post_crisis("%s has begun recovering (no new damage for %d hours)." % [_country_label(country_id), _states[country_id].quiet_hours])
	recovery_started.emit(country_id)


## Starts Recovering for a country now because of `cause` (Step 319: a random
## event), skipping the usual Collapsed + quiet-hours requirement. Same
## modifiers and the same ending rules (recovered below recovery_end_pressure,
## new damage, permanent collapse). False if it can't (unknown, already
## Recovering or permanently collapsed).
func begin_recovery(country_id: String, cause: String) -> bool:
	var c = get_country(country_id)
	if c == null or c.recovering or c.permanently_collapsed:
		return false
	c.recovering = true
	_register_recovery_modifiers(country_id, load_crisis_config())
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods:
		mods.refresh("Regional recovery")
	_post_crisis("%s has begun recovering (%s)." % [_country_label(country_id), cause])
	recovery_started.emit(country_id)
	return true


func _end_recovery(country_id: String, reason: String) -> void:
	_states[country_id].recovering = false
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods:
		mods.unregister_source(RECOVERY_SOURCE_PREFIX + country_id)
	match reason:
		"recovered":
			_post_crisis("%s has recovered (Crisis Pressure %d)." % [_country_label(country_id), int(_states[country_id].crisis_pressure)])
		"damage":
			_post_crisis("%s's recovery was interrupted by new damage." % _country_label(country_id))
		_:
			_post_crisis("%s's recovery has ended (permanent collapse)." % _country_label(country_id))
	recovery_ended.emit(country_id, reason)


## One source per country, replaced, never added twice: recovery can't stack
## with itself. It does stack with other recovery modifiers (opposition
## research, crisis stages) through the modifier manager.
func _register_recovery_modifiers(country_id: String, cfg: Resource = null) -> void:
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods == null:
		return
	var source: String = RECOVERY_SOURCE_PREFIX + country_id
	mods.unregister_source(source)
	for m in get_recovery_modifier_list(cfg):
		mods.register_temporary(source, String(m.target), String(m.operation), float(m.value), country_id, 0)


func is_collapsed(country_id: String) -> bool:
	var c = get_country(country_id)
	return c != null and is_collapse_stage(c.crisis_stage)


## The share of countries (0–1) in this stage or worse.
func get_crisis_share(stage: int) -> float:
	if _ids.is_empty():
		return 0.0
	var n := 0
	for id in _ids:
		if _states[id].crisis_stage >= stage:
			n += 1
	return float(n) / _ids.size()


## Every modifier the country's stage gives it (its stage's and every lower
## stage's, once each).
func get_country_crisis_modifiers(country_id: String) -> Array:
	var c = get_country(country_id)
	var out := []
	if c == null:
		return out
	for st in _crisis_stages:
		if st.stage <= c.crisis_stage:
			out.append_array(st.modifiers)
	return out


## An eligible regional event's chance in this country (for Phase 15's random
## regional events, pending): `base` × the country's "event_probability"
## (×1.5 at Emergency or worse), at most 1 (100%).
## A country's raw event_probability modifier (×1 normally, ×1.5 at
## Emergency or worse), not limited.
func get_event_factor(country_id: String) -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	return maxf(0.0, mods.get_value_for("event_probability", country_id, 1.0)) if mods else 1.0


# ---- continents (Step 298) --------------------------------------------------
# Each gameplay country's continent comes from data/world/country_info.json.

const COUNTRY_INFO_PATH := "res://data/world/country_info.json"
var _continent_of := {}          # country id -> continent name
var _continent_order := PackedStringArray()


func _load_continents() -> void:
	if not _continent_of.is_empty():
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(COUNTRY_INFO_PATH))
	if not data is Dictionary:
		return
	for e in data.get("countries", []):
		var c := String(e.get("continent", ""))
		_continent_of[String(e.get("id", ""))] = c
		if c != "" and not c in _continent_order:
			_continent_order.append(c)


## The continent of a country ("" if unknown).
func get_continent(country_id: String) -> String:
	_load_continents()
	return _continent_of.get(country_id, "")


## Every continent with at least one country, in file order.
func get_continents() -> PackedStringArray:
	_load_continents()
	var out := PackedStringArray()
	for c in _continent_order:
		if not get_continent_countries(c).is_empty():
			out.append(c)
	return out


## The countries on a continent, in world order.
func get_continent_countries(continent: String) -> PackedStringArray:
	_load_continents()
	var out := PackedStringArray()
	for id in _ids:
		if _continent_of.get(id, "") == continent:
			out.append(id)
	return out


## The continent's event_probability factor: the population-weighted average
## of its countries' factors (the fictional population weights used for
## global statistics). With zero total weight, the plain average; with no
## countries, 1. Pass `only` to average just some of its countries.
func get_continent_event_factor(continent: String, only: Array = []) -> float:
	return get_weighted_event_factor(Array(get_continent_countries(continent)) if only.is_empty() else only)


## The population-weighted average event_probability factor of some
## countries (every country when `ids` is empty; Step 299 uses it for global
## events). Zero total weight → the plain average.
func get_weighted_event_factor(ids: Array = []) -> float:
	if ids.is_empty():
		ids = Array(_ids)
	if ids.is_empty():
		return 1.0
	var weight_attr: StringName = load(GLOBAL_STATS.CONFIG_PATH).weight_attribute
	var total := 0.0
	var weights := 0.0
	var plain := 0.0
	for id in ids:
		var f := get_event_factor(id)
		var w: float = maxf(0.0, _states[id].get_value(weight_attr))
		total += f * w
		weights += w
		plain += f
	return total / weights if weights > 0.0 else plain / ids.size()


func get_event_probability(country_id: String, base: float) -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	var f: float = maxf(0.0, mods.get_value_for("event_probability", country_id, 1.0)) if mods else 1.0
	return clampf(base * f, 0.0, 1.0)


func _register_country_crisis_modifiers(country_id: String) -> void:
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods == null:
		return
	var source: String = CRISIS_SOURCE_PREFIX + country_id
	mods.unregister_source(source)   # never twice
	for m in get_country_crisis_modifiers(country_id):
		mods.register_temporary(source, String(m.target), String(m.operation), float(m.value), country_id, 0)


## The proportional world-wide penalties: for each stage with share_modifiers,
## max_value × (share of countries in that stage or worse), one global
## modifier per stage, recalculated whenever stages change.
func _register_share_modifiers() -> void:
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods == null:
		return
	for st in _crisis_stages:
		var source: String = CRISIS_SHARE_PREFIX + st.id
		mods.unregister_source(source)
		var share := get_crisis_share(st.stage)
		if share <= 0.0:
			continue
		for m in st.share_modifiers:
			var v: float = float(m.max_value) * share
			match String(m.operation):
				"percent": mods.register_percent(source, String(m.target), v, 1, {}, false)
				"add": mods.register_flat(source, String(m.target), v, 1, {}, false)


## The world-wide penalty from a stage now, as {"target", "value", "share",
## "max"} (empty if none), e.g. Data income −6.25% at 25% Strained or worse.
func get_crisis_share_penalty(stage_id: String) -> Dictionary:
	for st in _crisis_stages:
		if st.id == stage_id and not st.share_modifiers.is_empty():
			var m: Dictionary = st.share_modifiers[0]
			var share := get_crisis_share(st.stage)
			return {"target": String(m.target), "value": float(m.max_value) * share, "share": share, "max": float(m.max_value), "stage": st.name}
	return {}


func _register_all_crisis_modifiers() -> void:
	for id in _ids:
		_register_country_crisis_modifiers(id)
		if _states[id].recovering:
			_register_recovery_modifiers(id)
		_register_status_modifiers(id)
	_register_share_modifiers()
	_register_status_share_modifiers()
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods:
		mods.refresh("New world")


func _unregister_crisis_modifiers() -> void:
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods == null:
		return
	_damaged.clear()
	for id in _ids:
		mods.unregister_source(CRISIS_SOURCE_PREFIX + id)
		mods.unregister_source(RECOVERY_SOURCE_PREFIX + id)
		mods.unregister_source(STATUS_SOURCE_PREFIX + id)
		var si0 := _status_matrix()
		if si0:
			for sid in si0.get_status_ids():
				for n in range(1, _status_sources_to_clear(si0, sid) + 1):
					mods.unregister_source(status_source(id, sid, n))
	for st in _crisis_stages:
		mods.unregister_source(CRISIS_SHARE_PREFIX + st.id)
	var si := _status_matrix()
	if si:
		for eid in si.get_effect_ids():
			mods.unregister_source(STATUS_SHARE_PREFIX + eid)


# ---- gameplay statuses (Step 286) -----------------------------------------
# A country's statuses (CountryState.statuses) scale game effects through the
# status interaction matrix (StatusInteractions, data/rules/status_interactions.json).
# They are a separate layer next to the crisis stage and Recovering. Every
# effect goes through the central modifier manager:
#   scope "country": each status registers its own source,
#     "status:<country>:<status>", with one multiplier per effect (its matrix
#     cell). They share the stacking group "status": the modifier manager
#     multiplies them and keeps their combined multiplier within the matrix's
#     combine limits (0.5–2.0), touching no other modifier (Step 291);
#   scope "global_share": one world-wide percent modifier per effect, the sum of
#     each country's (combined multiplier − 1) ÷ number of countries, under
#     "status_share:<effect>": share-based, capped at the matrix value.
# Effects whose target is empty, and neutral (×1) cells, register nothing.

func _status_matrix() -> Node:
	return get_node_or_null(^"/root/StatusInteractions")


## Gives (on = true) or removes a gameplay status. Only statuses marked
## available in the matrix data can be given. Returns true if anything changed.
## Statuses are temporary and independent of the crisis stage: nothing ties
## one to a stage. Giving a status lasts its duration_hours (from
## data/rules/status_interactions.json) unless `hours` is given; giving it
## again while active never stacks: it only renews the time left to the full
## duration (if that is longer). Removing it (or expiry) unregisters all its
## modifiers. Returns true if anything changed.
## Natural activation during play is pending (Phase 15 event system); for now
## only this call and the DEBUG controls give statuses.
func set_country_status(country_id: String, status_id: String, on: bool, hours: int = -1) -> bool:
	var c = get_country(country_id)
	var si := _status_matrix()
	if c == null or si == null or (on and not si.is_available(status_id)):
		return false
	if not on:
		return _remove_country_status(country_id, status_id, false)
	var dur: int = maxi(1, hours if hours > 0 else si.get_status_duration(status_id))
	var nm: String = si.get_status_name(status_id)
	if status_id in c.statuses:
		var inst: Array = c.status_hours.get(status_id, [])
		var cap: int = si.get_max_stacks(status_id)
		if inst.size() < cap:
			# another instance, with its own source, duration and timer
			inst.append(dur)
			c.status_hours[status_id] = inst
			_refresh_status_modifiers(country_id, nm)
			_post_crisis("%s's %s status stacks: %d of %d (new instance %d h)." % [_country_label(country_id), nm, inst.size(), cap, dur])
			status_stacks_changed.emit(country_id, status_id, inst.size())
			return true
		# at the cap: refresh the instance with the shortest time left
		var low := 0
		for i in inst.size():
			if int(inst[i]) < int(inst[low]):
				low = i
		if int(inst[low]) >= dur:
			return false
		inst[low] = dur
		c.status_hours[status_id] = inst
		if cap == 1:
			_post_crisis("%s's %s status was renewed (%d h left)." % [_country_label(country_id), nm, dur])
		else:
			_post_crisis("%s's %s status was renewed: instance %d of %d refreshed to %d h." % [_country_label(country_id), nm, low + 1, cap, dur])
		return true
	var st: PackedStringArray = c.statuses.duplicate()
	st.append(status_id)
	st.sort()
	c.statuses = st
	c.status_hours[status_id] = [dur]
	_refresh_status_modifiers(country_id, si.get_status_name(status_id))
	_post_crisis("%s has become %s (for %d h)." % [_country_label(country_id), si.get_status_name(status_id), dur])
	country_status_changed.emit(country_id, status_id, true)
	return true


func _remove_country_status(country_id: String, status_id: String, expired: bool) -> bool:
	var c = get_country(country_id)
	if c == null or not status_id in c.statuses:
		return false
	var si := _status_matrix()
	var st: PackedStringArray = c.statuses.duplicate()
	st.remove_at(st.find(status_id))
	c.statuses = st
	c.status_hours.erase(status_id)
	var nm: String = si.get_status_name(status_id) if si else status_id
	_refresh_status_modifiers(country_id, nm)
	_post_crisis(("%s is no longer %s (expired)." if expired else "%s is no longer %s.") % [_country_label(country_id), nm])
	country_status_changed.emit(country_id, status_id, false)
	return true


func _refresh_status_modifiers(country_id: String, status_name: String) -> void:
	_register_status_modifiers(country_id)
	_register_status_share_modifiers()
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods:
		mods.refresh("Status " + status_name)


## Hourly, after the hour's effects have used the modifiers: every instance
## of every status counts down one hour and the ones that run out expire on
## their own, removing their modifiers (so an N-hour instance acts for exactly
## N hours); the status ends when its last instance does. Paused time never
## counts.
func count_down_country_statuses() -> void:
	var si := _status_matrix()
	for id in _ids:
		var c = _states[id]
		if c.statuses.is_empty():
			continue
		var gone := []
		var shrunk := []
		for sid in c.statuses:
			var inst: Array = []
			for h in c.status_hours.get(sid, [1]):
				if int(h) - 1 > 0:
					inst.append(int(h) - 1)
			var before: int = c.status_hours.get(sid, [1]).size()
			c.status_hours[sid] = inst
			if inst.is_empty():
				gone.append(sid)
			elif inst.size() < before:
				shrunk.append(sid)
		for sid in shrunk:
			var nm: String = si.get_status_name(sid) if si else sid
			_refresh_status_modifiers(id, nm)
			_post_crisis("A %s instance on %s expired (%d of %d left)." % [nm, _country_label(id), c.status_hours[sid].size(), si.get_max_stacks(sid) if si else 1])
			status_stacks_changed.emit(id, sid, c.status_hours[sid].size())
		for sid in gone:
			_remove_country_status(id, sid, true)


## Hours a status has left in a country: until its last instance ends (0 if
## it doesn't have it).
func get_status_hours_left(country_id: String, status_id: String) -> int:
	var h := get_status_instance_hours(country_id, status_id)
	return h.max() if not h.is_empty() else 0


## Hours left on each instance of a status, in instance order ([] if none).
func get_status_instance_hours(country_id: String, status_id: String) -> Array:
	var c = get_country(country_id)
	if c == null or not status_id in c.statuses:
		return []
	return c.status_hours.get(status_id, []).duplicate()


## How many instances of a status a country carries (0 if none).
func get_status_stacks(country_id: String, status_id: String) -> int:
	return get_status_instance_hours(country_id, status_id).size()


## "31 h" for one instance, "31 h, 12 h" for several.
func describe_status_hours(country_id: String, status_id: String) -> String:
	return ", ".join(get_status_instance_hours(country_id, status_id).map(func(h): return "%d h" % h))


func has_country_status(country_id: String, status_id: String) -> bool:
	var c = get_country(country_id)
	return c != null and status_id in c.statuses


func get_country_statuses(country_id: String) -> PackedStringArray:
	var c = get_country(country_id)
	return c.statuses.duplicate() if c else PackedStringArray()


## The share of countries (0–1) with this status.
func get_status_share(status_id: String) -> float:
	if _ids.is_empty():
		return 0.0
	var n := 0
	for id in _ids:
		if status_id in _states[id].statuses:
			n += 1
	return float(n) / _ids.size()


## The modifiers a country's statuses give it on its own (scope country):
## [{effect, target, operation "multiply", value}], neutral cells and
## unconnected effects left out.
func get_status_modifier_list(country_id: String) -> Array:
	var out := []
	var c = get_country(country_id)
	var si := _status_matrix()
	if c == null or si == null or c.statuses.is_empty():
		return out
	for sid in c.statuses:
		for n in c.status_hours.get(sid, [1]).size():
			for eid in si.get_effect_ids():
				var target: String = si.get_effect_target(eid)
				if target == "" or si.get_effect_scope(eid) != "country":
					continue
				var m: float = si.get_multiplier(sid, eid)
				if not is_equal_approx(m, 1.0):
					out.append({"status": sid, "instance": n + 1, "source": status_source(country_id, sid, n + 1), "effect": eid, "target": StringName(target), "operation": &"multiply", "value": m})
	return out


## The modifier source of one status instance in one country:
## "status:<country>:<status>" for the first instance,
## "status:<country>:<status>:<n>" for stacked instance n (Step 292).
static func status_source(country_id: String, status_id: String, instance: int = 1) -> String:
	return STATUS_SOURCE_PREFIX + country_id + ":" + status_id + ("" if instance <= 1 else ":%d" % instance)


func _status_sources_to_clear(si: Node, status_id: String) -> int:
	return maxi(si.get_max_stacks(status_id), 1) + 4   # a few beyond the cap, in case max_stacks was lowered


## Everything a country's statuses have registered (each status's own
## source, in status order): [{stat, kind, value, …, source}].
func get_status_registrations(country_id: String) -> Array:
	var out := []
	var mods := get_node_or_null(^"/root/Modifiers")
	var si := _status_matrix()
	if mods == null or si == null:
		return out
	for sid in si.get_status_ids():
		for n in range(1, _status_sources_to_clear(si, sid) + 1):
			out.append_array(mods.get_registered(status_source(country_id, sid, n)))
	return out


## The world-wide modifiers from statuses (scope global_share):
## [{effect, target, operation "percent", value}], value = 100 × Σ(combined
## multiplier − 1) ÷ countries, e.g. Upkeep +5% with a quarter of the world
## Volatile (+20% at most).
func get_status_share_modifier_list() -> Array:
	var out := []
	var si := _status_matrix()
	if si == null or _ids.is_empty():
		return out
	for eid in si.get_effect_ids():
		var target: String = si.get_effect_target(eid)
		if target == "" or si.get_effect_scope(eid) != "global_share":
			continue
		var sum := 0.0
		for id in _ids:
			if not _states[id].statuses.is_empty():
				var counts := {}
				for sid in _states[id].statuses:
					counts[sid] = _states[id].status_hours.get(sid, [1]).size()
				sum += si.get_stacked_multiplier(counts, eid) - 1.0
		var v := 100.0 * sum / _ids.size()
		if not is_zero_approx(v):
			out.append({"effect": eid, "target": StringName(target), "operation": &"percent", "value": v})
	return out


## Every effect a status has in play, for display: [{effect, name, value,
## target, scope}] with value the matrix multiplier (neutral ones included,
## target "" when not connected yet).
func describe_status(status_id: String) -> Array:
	var out := []
	var si := _status_matrix()
	if si == null:
		return out
	for eid in si.get_effect_ids():
		out.append({"effect": eid, "name": si.get_effect_name(eid), "value": si.get_multiplier(status_id, eid), "target": si.get_effect_target(eid), "scope": si.get_effect_scope(eid)})
	return out


## The country's multiplier on incoming harm to its sectors ("incoming_damage",
## ×1.25 while Volatile). Applied in change_sector_health before Resilience.
func get_incoming_damage_factor(country_id: String) -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	return maxf(0.0, mods.get_value_for("incoming_damage", country_id, 1.0)) if mods else 1.0


## One source per country, replaced, never added twice.
## Every status of a country registers its own source, replaced each time
## (never registered twice); sources of statuses it no longer has are removed.
## The old single combined source ("status:<country>") is removed too, so
## nothing applies twice.
func _register_status_modifiers(country_id: String) -> void:
	var mods := get_node_or_null(^"/root/Modifiers")
	var si := _status_matrix()
	if mods == null:
		return
	mods.unregister_source(STATUS_SOURCE_PREFIX + country_id)   # pre-Step 291 combined source
	if si:
		for sid in si.get_status_ids():
			for n in range(1, _status_sources_to_clear(si, sid) + 1):
				mods.unregister_source(status_source(country_id, sid, n))
	for m in get_status_modifier_list(country_id):
		mods.register_temporary(String(m.source), String(m.target), "multiply", float(m.value), country_id, 0, STATUS_GROUP)


func _register_status_share_modifiers() -> void:
	var mods := get_node_or_null(^"/root/Modifiers")
	var si := _status_matrix()
	if mods == null or si == null:
		return
	for eid in si.get_effect_ids():
		mods.unregister_source(STATUS_SHARE_PREFIX + eid)
	for m in get_status_share_modifier_list():
		mods.register_percent(STATUS_SHARE_PREFIX + String(m.effect), String(m.target), float(m.value), 1, {}, false)


func _country_label(country_id: String) -> String:
	var intel := get_node_or_null(^"/root/Intel")
	return intel.country_name(country_id) if intel else country_id


func _post_crisis(text: String) -> void:
	var intel := get_node_or_null(^"/root/Intel")
	if intel and intel.has_method("post"):
		intel.post("crisis", text)


## The crisis engine's editable settings (config/crisis_config.tres), or the
## defaults built into crisis_config.gd if the file is missing.
static func load_crisis_config() -> Resource:
	const PATH := "res://config/crisis_config.tres"
	if ResourceLoader.exists(PATH):
		return load(PATH)
	push_error("WorldState: cannot open %s; using built-in crisis settings" % PATH)
	return load("res://scripts/simulation/crisis_config.gd").new()


## Number of countries with a state.
func get_country_count() -> int:
	return _ids.size()


## All map country ids, in a fixed order. Returns a copy, so editing the
## result can't change WorldState's own list.
func get_country_ids() -> PackedStringArray:
	return _ids.duplicate()


func has_country(id: String) -> bool:
	return _states.has(id)


## The CountryState for a map country, or null if the id is unknown.
func get_country(id: String) -> RefCounted:
	return _states.get(id)


## All states, in the same fixed order as get_country_ids().
func get_all() -> Array:
	var out := []
	for id in _ids:
		out.append(_states[id])
	return out
