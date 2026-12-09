extends Node
## Status interaction matrix (Step 285): a configurable table of how fictional
## gameplay statuses (Volatile, Quarantine, Exhausted, Adapted, Resonant…)
## scale game effects (Damage, Recovery, Influence, Research, Upkeep…).
##
## Registered as the autoload "StatusInteractions". Pure simulation data, no
## interface. Everything comes from data/rules/status_interactions.json; the
## values are invented balance coefficients, provisional until Phase 21.
##
## Rules:
##   1. A multiplier above 1 amplifies the effect, below 1 weakens it, 1 is
##      neutral. Unknown statuses or effects, and missing cells, are neutral (1).
##   2. Several statuses on one target multiply together; each status counts
##      once however often it is listed (a status never stacks with itself),
##      and the result is clamped to combine.combined_min..combined_max.
##   3. Lookups never change any value.
##   4. Each effect may name the statistic it scales (target) and a scope;
##      WorldState turns a country's statuses into modifiers through it
##      (Step 286). Only statuses marked available can be placed in play.

const PATH := "res://data/rules/status_interactions.json"
## Where an effect applies: "country" = on each country with the status;
## "global_share" = world-wide, scaled by the share of countries with it.
const SCOPES := ["country", "global_share"]
## Hours a status lasts when its entry has no duration_hours.
const DEFAULT_DURATION := 48
## The modifier manager's stacking group for per-country status modifiers.
const STACKING_GROUP := "status"

## Emitted after the matrix is (re)loaded.
signal matrix_loaded(status_count: int, effect_count: int)

var source_path := ""
var combined_min := 0.5
var combined_max := 2.0
var _statuses := {}                    # id -> {"id", "name", "description"}
var _effects := {}                     # id -> {"id", "name", "description"}
var _status_order := PackedStringArray()
var _effect_order := PackedStringArray()
var _matrix := {}                      # status id -> {effect id: float}
var _problems := PackedStringArray()


func _ready() -> void:
	load_file(PATH)
	print("StatusInteractions: loaded %d statuses × %d effects from %s%s" % [_status_order.size(), _effect_order.size(), source_path,
		"" if _problems.is_empty() else " (%d problem%s: %s)" % [_problems.size(), "" if _problems.size() == 1 else "s", "; ".join(_problems)]])


## Loads the matrix from a JSON file. Returns false (and keeps nothing) if the
## file is missing or unreadable.
func load_file(path: String) -> bool:
	source_path = path
	var text := FileAccess.get_file_as_string(path)
	var data = JSON.parse_string(text) if text != "" else null
	if not data is Dictionary:
		_clear()
		_problems.append("could not read %s" % path)
		return false
	load_data(data)
	return true


## Loads the matrix from an already-parsed dictionary (same format as the file).
func load_data(data: Dictionary) -> void:
	_clear()
	var combine: Dictionary = data.get("combine", {}) if data.get("combine") is Dictionary else {}
	combined_min = _positive(combine.get("combined_min", 0.5), 0.5, "combine.combined_min")
	combined_max = _positive(combine.get("combined_max", 2.0), 2.0, "combine.combined_max")
	if combined_min > combined_max:
		_problems.append("combine.combined_min %s is above combined_max %s (swapped)" % [combined_min, combined_max])
		var t := combined_min; combined_min = combined_max; combined_max = t
	_status_order = _read_list(data.get("statuses", []), _statuses, "status")
	_effect_order = _read_list(data.get("effects", []), _effects, "effect")
	var m = data.get("matrix", {})
	if not m is Dictionary:
		_problems.append("matrix is not an object")
		m = {}
	for sid in m:
		if not _statuses.has(sid):
			_problems.append("matrix row \"%s\" is not a listed status (ignored)" % sid)
	for sid in _status_order:
		var row = m.get(sid, {})
		if not row is Dictionary:
			_problems.append("matrix row \"%s\" is not an object" % sid)
			row = {}
		var cells := {}
		for eid in row:
			if not _effects.has(eid):
				_problems.append("matrix cell %s/%s: \"%s\" is not a listed effect (ignored)" % [sid, eid, eid])
		for eid in _effect_order:
			if not row.has(eid):
				_problems.append("matrix cell %s/%s is missing (neutral 1)" % [sid, eid])
				cells[eid] = 1.0
			else:
				cells[eid] = _positive(row[eid], 1.0, "matrix cell %s/%s" % [sid, eid])
		_matrix[sid] = cells
	# The combined-status clamp lives in the central modifier manager as the
	# stacking limit of the "status" group (Step 291).
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods and mods.has_method("set_stacking_limit"):
		mods.set_stacking_limit(STACKING_GROUP, combined_min, combined_max)
		mods.refresh("Status interaction matrix loaded")
	matrix_loaded.emit(_status_order.size(), _effect_order.size())


func _clear() -> void:
	_statuses.clear(); _effects.clear(); _matrix.clear()
	_status_order = PackedStringArray(); _effect_order = PackedStringArray()
	_problems = PackedStringArray()
	combined_min = 0.5; combined_max = 2.0


func _read_list(list, into: Dictionary, kind: String) -> PackedStringArray:
	var order := PackedStringArray()
	if not list is Array:
		_problems.append("%ses is not a list" % kind)
		return order
	for e in list:
		var id := str(e.get("id", "")) if e is Dictionary else ""
		if id == "":
			_problems.append("a %s has no id (ignored)" % kind)
		elif into.has(id):
			_problems.append("%s \"%s\" is listed twice (second ignored)" % [kind, id])
		else:
			into[id] = {"id": id, "name": str(e.get("name", id)), "description": str(e.get("description", "")),
				"available": bool(e.get("available", false)), "duration_hours": maxi(1, int(e.get("duration_hours", DEFAULT_DURATION))), "max_stacks": maxi(1, int(e.get("max_stacks", 1))), "target": str(e.get("target", "")), "scope": str(e.get("scope", "country"))}
			if kind == "effect" and not into[id].scope in SCOPES:
				_problems.append("effect \"%s\": unknown scope \"%s\" (using country)" % [id, into[id].scope])
				into[id].scope = "country"
			order.append(id)
	return order


func _positive(v, fallback: float, where: String) -> float:
	if (v is float or v is int) and is_finite(float(v)) and float(v) > 0.0:
		return float(v)
	_problems.append("%s must be a positive number, got %s (using %s)" % [where, v, fallback])
	return fallback


# ---- queries --------------------------------------------------------------

func get_status_ids() -> PackedStringArray: return _status_order.duplicate()
func get_effect_ids() -> PackedStringArray: return _effect_order.duplicate()
func has_status(id: String) -> bool: return _statuses.has(id)
func has_effect(id: String) -> bool: return _effects.has(id)
func get_status_name(id: String) -> String: return _statuses.get(id, {}).get("name", id)
func get_effect_name(id: String) -> String: return _effects.get(id, {}).get("name", id)
func get_problems() -> PackedStringArray: return _problems.duplicate()
## Whether a status can be placed in play (available true in the data; Step 286: Volatile).
func is_available(id: String) -> bool: return _statuses.get(id, {}).get("available", false)
## The statistic an effect scales ("" = not connected yet) and its scope.
## Hours a status lasts once given (duration_hours, at least 1).
func get_status_duration(id: String) -> int: return _statuses.get(id, {}).get("duration_hours", DEFAULT_DURATION)
## How many instances of a status one country can carry (max_stacks, at least 1; Step 292).
func get_max_stacks(id: String) -> int: return _statuses.get(id, {}).get("max_stacks", 1)
func get_effect_target(id: String) -> String: return _effects.get(id, {}).get("target", "")
func get_effect_scope(id: String) -> String: return _effects.get(id, {}).get("scope", "country")
func get_status_description(id: String) -> String: return _statuses.get(id, {}).get("description", "")


## The multiplier one status applies to one effect (1 = neutral; unknown → 1).
func get_multiplier(status_id: String, effect_id: String) -> float:
	return float(_matrix.get(status_id, {}).get(effect_id, 1.0))


## The combined multiplier of several statuses on one effect: each distinct
## status counted once, multiplied together, clamped to the combine limits.
## No statuses (or only unknown ones) → 1.
func get_combined_multiplier(status_ids, effect_id: String) -> float:
	var seen := {}
	var product := 1.0
	for sid in status_ids:
		var s := str(sid)
		if seen.has(s) or not _matrix.has(s):
			continue
		seen[s] = true
		product *= get_multiplier(s, effect_id)
	if seen.is_empty():
		return 1.0
	return clampf(product, combined_min, combined_max)


## The combined multiplier of stacked statuses on one effect: counts is
## {status id: instances}; each instance multiplies (cell ^ instances), then the
## combine limits apply. With one instance each this equals
## get_combined_multiplier.
func get_stacked_multiplier(counts: Dictionary, effect_id: String) -> float:
	var product := 1.0
	var any := false
	for sid in _status_order:
		var n := int(counts.get(sid, 0))
		if n > 0:
			any = true
			product *= pow(get_multiplier(sid, effect_id), n)
	return clampf(product, combined_min, combined_max) if any else 1.0


## Applies the combined multiplier to a value and returns the result; the value
## passed in is never changed.
func apply(value: float, status_ids, effect_id: String) -> float:
	return value * get_combined_multiplier(status_ids, effect_id)


## Whether a multiplier amplifies (1), weakens (−1) or leaves (0) the effect.
static func direction(multiplier: float) -> int:
	return 1 if multiplier > 1.0 else (-1 if multiplier < 1.0 else 0)
