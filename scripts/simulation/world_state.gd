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

const COUNTRY_STATE := preload("res://scripts/simulation/country_state.gd")
const GENERATOR := preload("res://scripts/simulation/country_generator.gd")
const GLOBAL_STATS := preload("res://scripts/simulation/global_stats.gd")
const CONNECTIVITY_GRAPH := preload("res://scripts/simulation/connectivity_graph.gd")

const SECTOR_STATE := preload("res://scripts/simulation/sector_state.gd")

## Where the list of map countries comes from.
const REGIONS_PATH := "res://data/world/regions.json"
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
		# Derived: the old generated value is gone; it follows the sectors.
		s.infrastructure_health = get_infrastructure_health(id)
	_graph = CONNECTIVITY_GRAPH.build(_ids, world_seed)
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
	s.health += amount if ignore_resilience else s.apply_resilience(amount)
	sector_changed.emit(country_id, sector_id, s.health)
	_sync_infrastructure(country_id)
	return s.health


## Hourly sector work, in a fixed order: status effects first, then recovery.
## Hourly sector work, in a fixed order: status effects change Health, then
## recovery (using the recovery modifiers of every effect still active this
## tick), then Adaptation fades on sectors left alone, then effects count down
## and the finished ones expire. So an effect
## lasting N ticks acts on Health and on recovery for exactly N ticks.
func _on_sim_tick() -> void:
	update_meters()
	apply_world_pressure()
	apply_status_effect_ticks()
	recover_sectors()
	decay_adaptation()
	decay_stress()
	count_down_status_effects()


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
func recover_sectors() -> void:
	for sector in _sectors:
		for id in _ids:
			var s = _states[id].get_sector(sector.id)
			if s == null or s.health >= SECTOR_STATE.MAX_VALUE:
				continue
			var rate := get_recovery_rate(id, sector.id)
			if rate > 0.0:
				change_sector_health(id, sector.id, minf(rate, SECTOR_STATE.MAX_VALUE - s.health))


## Current recovery rate (Health per tick) of one sector in one country:
## its base recovery_per_tick (data/world/sectors.json) changed by the
## temporary recovery modifiers of its active status effects, combined like
## upgrade modifiers:
##   rate = (base + Σ recovery_add) × (1 + Σ recovery_percent / 100)
## times (1 − Stress/100), and never below 0 (a negative modifier can slow or
## stop recovery, never turn it into damage). 0 while the sector is disabled
## or an effect suspends its recovery (e.g. Stasis). Negative modifiers are incoming negative effects, so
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
	return maxf(0.0, (base + add) * maxf(0.0, 1.0 + percent / 100.0) * (1.0 - s.stress / SECTOR_STATE.MAX_VALUE) * get_world_recovery_factor())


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
## the player's resource regeneration or AI Integrity recovery.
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
	if drain > 0.0:
		for id in _ids:
			apply_stability_loss(id, drain)
	var decay := get_world_value("sector_decay", 0.0)
	if decay > 0.0:
		for id in _ids:
			for sector in _sectors:
				change_sector_health(id, sector.id, -decay)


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
	var attr: StringName = load(GLOBAL_STATS.CONFIG_PATH).stability_attribute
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
	var v: float = s.change_value(attribute, amount)
	# Full-influence rule: AI influence raised to full_influence_snap (99.95 by
	# default, config/player_config.tres) or more counts as exactly 100.
	if attribute == &"ai_influence" and amount > 0.0 and v < COUNTRY_STATE.MAX_VALUE and v >= _full_influence_snap():
		s.set_value(attribute, COUNTRY_STATE.MAX_VALUE)
		v = COUNTRY_STATE.MAX_VALUE
	country_changed.emit(country_id, attribute, v)
	_announce_global_stability()
	return v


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
