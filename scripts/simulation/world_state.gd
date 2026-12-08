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

const COUNTRY_STATE := preload("res://scripts/simulation/country_state.gd")
const GENERATOR := preload("res://scripts/simulation/country_generator.gd")
const GLOBAL_STATS := preload("res://scripts/simulation/global_stats.gd")
const CONNECTIVITY_GRAPH := preload("res://scripts/simulation/connectivity_graph.gd")

## Where the list of map countries comes from.
const REGIONS_PATH := "res://data/world/regions.json"

var _states := {}                       # id -> CountryState
var _ids := PackedStringArray()         # map country ids, in file order


## Emitted after a country's attribute is changed through change_attribute().
signal country_changed(country_id: String, attribute: StringName, new_value: float)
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
	for id in _ids:
		var s = COUNTRY_STATE.new(id)
		GENERATOR.generate(s, config)
		_states[id] = s
	_graph = CONNECTIVITY_GRAPH.build(_ids, world_seed)
	world_reset.emit()
	_announce_global_stability()


## The abstract connectivity graph between countries (a ConnectivityGraph).
## Rebuilt by reset(), with weights from the world seed.
func get_connectivity() -> RefCounted:
	return _graph


## Changes one attribute of one country by `amount` (clamped to 0–100) and
## announces it with country_changed. Returns the new value, or -1 if the
## country or attribute is unknown. This is the single entry point other
## systems (and debug tools) should use to change a country.
func change_attribute(country_id: String, attribute: StringName, amount: float) -> float:
	var s = get_country(country_id)
	if s == null or not COUNTRY_STATE.is_attribute(attribute):
		push_error("WorldState: can't change %s.%s" % [country_id, attribute])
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
