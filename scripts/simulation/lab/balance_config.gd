extends RefCounted
## The balance configuration (Phase 21, Steps 400–402): every base gameplay
## coefficient the Simulation Laboratory can change, export and import.
##
## Coefficients come from two places:
##   - every exported number in the gameplay config resources (config/*.tres,
##     except display-only ones): changed on the loaded resource, which every
##     system reads, so new campaigns use the new value at once;
##   - the endgame and outcome rates kept in JSON (EXTRA), changed on the
##     system that loaded them.
## Changes live in memory for this session (the files on disk are untouched)
## until exported. A balance file is JSON: {"format", "version", "values":
## {coefficient id: value}}; importing applies every known id and reports the
## unknown ones.

const FORMAT := "extinction-os-balance"
const VERSION := 1
const CONFIG_DIR := "res://config"
## Display-only resources (not gameplay).
const EXCLUDED := ["map_coloring_config.tres", "intel_config.tres"]
## Coefficients kept in JSON rule files: id -> [autoload, property, label].
const EXTRA := {
	"endgame.global_collapse_threshold": ["Endgame", "threshold", "Endgame: Global Collapse threshold (%)"],
	"endgame.victory_progress_per_hour": ["Endgame", "progress_per_hour", "Endgame: victory progress per hour"],
	"endgame.victory_decay_per_hour": ["Endgame", "decay_per_hour", "Endgame: victory decay per hour"],
	"outcomes.max_duration_days": ["GameOutcomeManager", "max_duration_days", "Outcomes: maximum campaign days (Cold War)"],
	"outcomes.silent_world_max_exposure": ["GameOutcomeManager", "silent_world_max_exposure", "Outcomes: Silent World maximum Exposure"],
	"outcomes.ascension_min_autonomy": ["GameOutcomeManager", "ascension_min_autonomy", "Outcomes: Machine Ascension Autonomy"],
	"outcomes.ascension_hours": ["GameOutcomeManager", "ascension_hours", "Outcomes: Machine Ascension hours"],
}

var _tree: SceneTree
var _defaults := {}     # id -> value when first listed (for reset and "changed")


func _init(tree: SceneTree = null) -> void:
	_tree = tree if tree else Engine.get_main_loop()
	for c in list():
		_defaults[c.id] = c.value


## Every coefficient: [{"id", "group", "name", "label", "value", "type"
## (TYPE_INT | TYPE_FLOAT)}], grouped by source, in file/property order.
func list() -> Array:
	var out := []
	var files := Array(DirAccess.get_files_at(CONFIG_DIR)).filter(func(f): return f.get_extension() == "tres" and not f in EXCLUDED)
	files.sort()
	for f in files:
		var res: Resource = load(CONFIG_DIR.path_join(f))
		if res == null:
			continue
		for p in res.get_property_list():
			if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.usage & PROPERTY_USAGE_EDITOR):
				continue
			if not p.type in [TYPE_INT, TYPE_FLOAT] or String(p.name).begins_with("print_"):
				continue
			var group: String = f.get_basename()
			out.append({"id": group + "." + p.name, "group": group, "name": p.name, "label": String(p.name).capitalize(), "value": res.get(p.name), "type": p.type})
	for id in EXTRA:
		var n := _node(EXTRA[id][0])
		if n:
			var v = n.get(EXTRA[id][1])
			out.append({"id": id, "group": id.get_slice(".", 0), "name": EXTRA[id][1], "label": EXTRA[id][2], "value": v, "type": typeof(v)})
	return out


func get_value(id: String) -> Variant:
	var t := _target(id)
	return t[0].get(t[1]) if not t.is_empty() else null


## Sets one coefficient (cast to its type). False if unknown or not a number.
func set_value(id: String, v: Variant) -> bool:
	var t := _target(id)
	if t.is_empty() or not typeof(v) in [TYPE_INT, TYPE_FLOAT]:
		return false
	var cur = t[0].get(t[1])
	t[0].set(t[1], int(round(v)) if typeof(cur) == TYPE_INT else float(v))
	return true


func get_default(id: String) -> Variant:
	return _defaults.get(id)


## Ids whose value differs from the value at startup.
func changed_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for c in list():
		if _defaults.has(c.id) and c.value != _defaults[c.id]:
			out.append(c.id)
	return out


func reset_all() -> void:
	for id in _defaults:
		set_value(id, _defaults[id])


## Step 401: the whole configuration as a balance document.
func export_dict() -> Dictionary:
	var values := {}
	for c in list():
		values[c.id] = c.value
	return {"format": FORMAT, "version": VERSION, "values": values}


func export_file(path: String) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(export_dict(), "  ", false, true))
	f.close()
	return true


## Step 402: applies a balance document. Returns {"ok", "applied", "unknown",
## "problems"}; nothing changes if the document itself is invalid.
func import_dict(d: Variant) -> Dictionary:
	var out := {"ok": false, "applied": 0, "unknown": PackedStringArray(), "problems": PackedStringArray()}
	if typeof(d) != TYPE_DICTIONARY or String(d.get("format", "")) != FORMAT:
		out.problems.append("not a balance configuration")
		return out
	if int(d.get("version", 0)) > VERSION:
		out.problems.append("made by a newer version")
		return out
	var values = d.get("values", {})
	if typeof(values) != TYPE_DICTIONARY:
		out.problems.append("no values")
		return out
	for id in values:
		if _target(String(id)).is_empty():
			out.unknown.append(String(id))
		elif set_value(String(id), values[id]):
			out.applied += 1
		else:
			out.problems.append("%s: not a number" % id)
	out.ok = out.problems.is_empty()
	return out


func import_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "applied": 0, "unknown": PackedStringArray(), "problems": PackedStringArray(["file not found"])}
	return import_dict(JSON.parse_string(FileAccess.get_file_as_string(path)))


## [object, property] for an id, or [] if unknown.
func _target(id: String) -> Array:
	if EXTRA.has(id):
		var n := _node(EXTRA[id][0])
		return [n, EXTRA[id][1]] if n else []
	var group := id.get_slice(".", 0)
	var prop := id.substr(group.length() + 1)
	var path := CONFIG_DIR.path_join(group + ".tres")
	if group == "" or prop == "" or group + ".tres" in EXCLUDED or not ResourceLoader.exists(path):
		return []
	var res: Resource = load(path)
	for p in res.get_property_list():
		if p.name == prop and p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.type in [TYPE_INT, TYPE_FLOAT]:
			return [res, prop]
	return []


func _node(n: String) -> Node:
	return _tree.root.get_node_or_null(NodePath(n)) if _tree else null
