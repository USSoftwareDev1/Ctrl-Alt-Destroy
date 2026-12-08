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

var _states := {}                       # id -> CountryState
var _ids := PackedStringArray()         # map country ids, in file order
var _sectors := []                      # [{id, name}] from sectors.json, in file order
var _status_thresholds := []            # from sectors.json, highest min_health first
var _effect_defs := {}                  # effect id -> definition, from status_effects.json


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
	apply_status_effect_ticks()
	recover_sectors()
	decay_adaptation()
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
## definition's duration_ticks. If the sector already has that effect, its
## timer restarts instead (never two copies). Returns false (with an error) if
## the country, sector or effect is unknown.
## Adaptation: if this effect has been placed on this sector before (active
## or long expired), the sector's Adaptation to it rises by the sector's
## adaptation_per_repeat (data/world/sectors.json), up to 100; the first
## placement only records it at 0.
func apply_status_effect(country_id: String, sector_id: StringName, effect_id: StringName) -> bool:
	var c = get_country(country_id)
	var s = c.get_sector(sector_id) if c else null
	var def = _effect_defs.get(effect_id)
	if s == null or def == null:
		push_error("WorldState: can't apply status effect %s to %s of %s" % [effect_id, sector_id, country_id])
		return false
	# Adaptation: the first placement is only recorded; every repeat of the
	# same effect raises the sector's Adaptation to it.
	if s.has_seen_effect(effect_id):
		s.set_adaptation(effect_id, s.get_adaptation(effect_id) + _sector_value(sector_id, "adaptation_per_repeat"))
	else:
		s.set_adaptation(effect_id, 0.0)
	var existing = _find_effect(s, effect_id)
	if existing:
		existing.remaining_ticks = def.duration_ticks
	else:
		s.active_effects.append(STATUS_EFFECT.new(effect_id, def.duration_ticks))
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
## "recovery_percent"}, ...]}: returns {id ->
## definition} in file order. duration_ticks is at least 1 (default 1);
## health_per_tick, recovery_add and recovery_percent default to 0. Entries without an id, or repeating one, are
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
		out[id] = {"id": id, "name": String(e.get("name", String(id).capitalize())), "duration_ticks": maxi(1, int(e.get("duration_ticks", 1))), "health_per_tick": float(e.get("health_per_tick", 0.0)), "recovery_add": float(e.get("recovery_add", 0.0)), "recovery_percent": float(e.get("recovery_percent", 0.0))}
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
## and never below 0 (a negative modifier can slow or stop recovery, never
## turn it into damage). Negative modifiers are incoming negative effects, so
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
		add += s.apply_resilience(def.get("recovery_add", 0.0))
		percent += s.apply_resilience(def.get("recovery_percent", 0.0))
	return maxf(0.0, (base + add) * maxf(0.0, 1.0 + percent / 100.0))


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
## average of all its sectors' Health, each counting by its sector's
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
		total += s.health * w
		weights += w
		plain += s.health
		n += 1
	if n == 0:
		return 0.0
	return total / weights if weights > 0.0 else plain / n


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
		out.append({"id": id, "name": String(e.get("name", String(id).capitalize())), "start_health": float(e.get("start_health", 100.0)), "start_resilience": clampf(float(e.get("start_resilience", 0.0)), 0.0, 100.0), "recovery_per_tick": maxf(0.0, float(e.get("recovery_per_tick", 0.0))), "adaptation_per_repeat": maxf(0.0, float(e.get("adaptation_per_repeat", 0.0))), "adaptation_decay_per_tick": maxf(0.0, float(e.get("adaptation_decay_per_tick", 0.0))), "infrastructure_weight": maxf(0.0, float(e.get("infrastructure_weight", 1.0)))})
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
