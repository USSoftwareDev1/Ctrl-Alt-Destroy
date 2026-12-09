class_name StatRegistry
extends RefCounted
## Centralized registry of modifiable gameplay statistics (Phase 11).
##
## Every number that a modifier can change (upgrades, abilities, AI status
## effects, world events, world meters) is listed once in
## data/rules/stat_registry.json, by id: the name other systems use as a
## modifier "target". Systems never need to know about each other: one
## publishes a modifier on a stat id, another reads that stat id, and the
## registry is the shared vocabulary between them.
##
## Each stat: {"id", "name", "read_by", "description", "min", "max"}.
## read_by names the system that reads it, or NOT_READ ("not read yet") for
## stats that are stored and shown but have no system using them yet. min and
## max are the lowest and highest value the statistic may have once every
## modifier is combined, the L and U in V = clamp((B + A)(1 + M)Q, L, U);
## null (or missing) = no limit on that side.
##
## Pure simulation data, no interface. The Modifiers global owns the game's
## registry (Modifiers.registry).

const PATH := "res://data/rules/stat_registry.json"
## read_by value for stats no system reads yet.
const NOT_READ := "not read yet"

var source_path: String = ""
var _stats := {}                     # id -> {"id", "name", "read_by", "description"}
var _order := PackedStringArray()    # ids in file order
var _problems := PackedStringArray() # load problems


## Loads the registry from `path` (default: the game's file).
static func load_file(path: String = PATH) -> RefCounted:
	var r = load("res://scripts/simulation/stat_registry.gd").new()
	r.source_path = path
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("stats")) != TYPE_ARRAY:
		r._problems.append("cannot read a \"stats\" list from %s" % path)
		return r
	r.add_entries(parsed.stats)
	return r


## Adds stats from a list of dictionaries (the file's "stats" shape).
func add_entries(entries: Array) -> void:
	for i in entries.size():
		var e = entries[i]
		if typeof(e) != TYPE_DICTIONARY:
			_problems.append("entry %d skipped: not an object" % (i + 1))
			continue
		var id := String(e.get("id", "")).strip_edges()
		if id.is_empty() or not id.is_valid_ascii_identifier():
			_problems.append("entry %d skipped: missing or invalid id '%s'" % [i + 1, id])
			continue
		if _stats.has(id):
			_problems.append("entry %d skipped: id '%s' is already registered" % [i + 1, id])
			continue
		var lo = _limit(e.get("min"))
		var hi = _limit(e.get("max"))
		if lo != null and hi != null and lo > hi:
			_problems.append("'%s': min %s is above max %s; limits ignored" % [id, lo, hi])
			lo = null
			hi = null
		_stats[id] = {"id": id, "name": String(e.get("name", id)), "read_by": String(e.get("read_by", NOT_READ)),
			"description": String(e.get("description", "")), "min": lo, "max": hi}
		if String(e.get("pending_system", "")) != "":
			_stats[id]["pending_system"] = String(e.pending_system)
		if String(e.get("owner", "")) != "":
			_stats[id]["owner"] = String(e.owner)   # whose statistic it is, when no system reads it yet (e.g. "Opposition")
		_order.append(id)


# A limit from the data: a number, or null for none (anything else: none).
static func _limit(v) -> Variant:
	return float(v) if typeof(v) in [TYPE_INT, TYPE_FLOAT] and not is_nan(float(v)) else null


## Every registered stat id, in file order (a copy).
func get_ids() -> PackedStringArray:
	return _order.duplicate()


## Number of registered stats.
func get_count() -> int:
	return _order.size()


func has_stat(id: String) -> bool:
	return _stats.has(id)


## A stat's entry (a copy), or {} if it isn't registered.
func get_stat(id: String) -> Dictionary:
	return _stats.get(id, {}).duplicate()


## A stat's player-facing name ("" if it isn't registered).
func get_stat_name(id: String) -> String:
	return _stats[id].name if _stats.has(id) else ""


## True if some system reads the stat (read_by isn't "not read yet").
## Unregistered ids: false.
func is_read(id: String) -> bool:
	return _stats.has(id) and _stats[id].read_by != NOT_READ


## A stat's minimum (null = none, or not registered).
func get_min(id: String) -> Variant:
	return _stats[id].min if _stats.has(id) else null


## A stat's maximum (null = none, or not registered).
func get_max(id: String) -> Variant:
	return _stats[id].max if _stats.has(id) else null


## `value` kept within the stat's min and max (unchanged if it has none, or
## isn't registered).
func clamp_value(id: String, value: float) -> float:
	if not _stats.has(id):
		return value
	var lo = _stats[id].min
	var hi = _stats[id].max
	if lo != null and value < lo:
		value = lo
	if hi != null and value > hi:
		value = hi
	return value


## The pending systems list: {system name: [stat ids waiting for it]}, for
## stats no system reads yet that name the system that will (pending_system).
func get_pending_systems() -> Dictionary:
	var out := {}
	for id in _order:
		var s: String = _stats[id].get("pending_system", "")
		if s != "":
			out.get_or_add(s, []).append(id)
	return out


## The system a not-yet-read stat waits for ("" if none is named).
func get_pending_system(id: String) -> String:
	return _stats.get(id, {}).get("pending_system", "")


## The ids among `targets` that aren't registered, without repeats, in order.
func find_unregistered(targets: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for t in targets:
		var id := String(t)
		if not _stats.has(id) and not out.has(id):
			out.append(id)
	return out


## Problems found when loading (empty if none).
func get_problems() -> PackedStringArray:
	return _problems.duplicate()
