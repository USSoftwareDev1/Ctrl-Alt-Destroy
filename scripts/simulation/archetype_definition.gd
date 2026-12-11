extends RefCounted
## One starting AI archetype (Phase 19, Step 376): starting resources and
## modifiers, plus its descriptions and icon (Step 383). Data only: every
## archetype runs on the same engine (Step 384); the Archetypes autoload
## applies it through the existing modifier system.

const PROPERTIES: Array[StringName] = [&"id", &"name", &"tagline", &"description", &"starting_description",
	&"icon", &"starting_resources", &"modifiers", &"random_modifiers"]

## Starting resources an archetype may set (ai_integrity as a percent of its maximum).
const RESOURCES := ["data", "compute", "energy", "ai_integrity", "exposure"]
const OPERATIONS := ["add", "percent", "multiply"]
const SHAPES := ["hexagon", "ghost", "brain", "star", "sphere", "circle"]

var id: String = ""
var name: String = ""
var tagline: String = ""
var description: String = ""
var starting_description: String = ""
var icon: Dictionary = {"shape": "circle", "color": "#ffffff", "image": ""}
var starting_resources: Dictionary = {}
var modifiers: Array = []
var random_modifiers: Dictionary = {}   # {"count", "pool": [modifier, …]} or {}


static func from_dict(d: Dictionary) -> RefCounted:
	var a = load("res://scripts/simulation/archetype_definition.gd").new()
	a.id = String(d.get("id", "")).strip_edges()
	a.name = String(d.get("name", a.id))
	a.tagline = String(d.get("tagline", ""))
	a.description = String(d.get("description", ""))
	a.starting_description = String(d.get("starting_description", ""))
	var ic = d.get("icon", {})
	if typeof(ic) == TYPE_DICTIONARY:
		a.icon = {"shape": String(ic.get("shape", "circle")), "color": String(ic.get("color", "#ffffff")), "image": String(ic.get("image", ""))}
	var sr = d.get("starting_resources", {})
	a.starting_resources = {}
	if typeof(sr) == TYPE_DICTIONARY:
		for k in sr:
			a.starting_resources[String(k)] = float(sr[k])
	a.modifiers = []
	for m in d.get("modifiers", []):
		if typeof(m) == TYPE_DICTIONARY:
			a.modifiers.append({"target": String(m.get("target", "")), "operation": String(m.get("operation", "")), "value": float(m.get("value", 0.0))})
	var rm = d.get("random_modifiers", {})
	a.random_modifiers = {}
	if typeof(rm) == TYPE_DICTIONARY and not rm.is_empty():
		var pool := []
		for m in rm.get("pool", []):
			pool.append({"target": String(m.get("target", "")), "operation": String(m.get("operation", "")), "value": float(m.get("value", 0.0))})
		a.random_modifiers = {"count": int(rm.get("count", 0)), "pool": pool}
	return a


func to_dict() -> Dictionary:
	var d := {}
	for p in PROPERTIES:
		d[String(p)] = get(p)
	return d


## Problems with this archetype; `has_stat` checks a statistic is registered.
func get_problems(has_stat: Callable) -> PackedStringArray:
	var out := PackedStringArray()
	if id == "":
		out.append("an archetype has no id")
	for k in starting_resources:
		if not k in RESOURCES:
			out.append("%s: unknown starting resource '%s'" % [id, k])
	if not String(icon.shape) in SHAPES:
		out.append("%s: unknown icon shape '%s'" % [id, icon.shape])
	var all: Array = modifiers + random_modifiers.get("pool", [])
	for m in all:
		if not m.operation in OPERATIONS:
			out.append("%s: unknown operation '%s'" % [id, m.operation])
		if has_stat.is_valid() and not has_stat.call(m.target):
			out.append("%s: unknown statistic '%s'" % [id, m.target])
	if not random_modifiers.is_empty() and int(random_modifiers.count) > random_modifiers.pool.size():
		out.append("%s: random_modifiers picks more than its pool holds" % id)
	return out
