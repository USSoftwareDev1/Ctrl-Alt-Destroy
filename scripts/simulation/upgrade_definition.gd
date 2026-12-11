class_name UpgradeDefinition
extends RefCounted
## The definition of one upgrade (research item): everything the game needs to
## know about it, as plain data. One reusable structure for every upgrade, so
## upgrades are written as data (dictionaries / JSON), never as custom code.
##
## Pure simulation data, no interface code. It describes an upgrade; it doesn't
## buy, research or apply it (that's for later steps).
##
## Properties (property name — purpose):
##   id              unique internal identifier, e.g. "neural_compression"
##   name            player-facing name
##   description     explanation of the upgrade
##   category        research tree classification, e.g. "Propagation"
##   cost            Data points required (0 or more)
##   tier            research progression level (1 or more)
##   prerequisites   upgrades that must be owned first: every entry must be met;
##                   an entry "a|b|c" is met by owning any one of them
##   exclusions      ids of upgrades that can't be owned alongside this one
##   exclusive_group name of a mutually exclusive group ("" = none): only one
##                   upgrade with the same group name can be owned at a time
##   modifiers       numerical effects, a list of dictionaries such as
##                   {"target": "influence_growth_modifier", "operation": "multiply", "value": 1.2}
##                   combined by the Modifiers global (modifier_manager.gd)
##                   while the upgrade is owned.
##                   target: the value it changes (e.g. "max_compute");
##                   operation (OPERATIONS), positive or negative:
##                     "add"      value is added            (+10, or −10)
##                     "multiply" value multiplies it       (×1.2, or ×0.8; never negative)
##                     "percent"  changes it by value %     (+10%, or −10%)
##                     "unlock"   unlocks the target (e.g. an ability); value is ignored
##   upkeep          recurring resource cost per simulated hour, e.g.
##                   {"compute": 2.0, "energy": 1.0} (player resource names)
##   research_time   simulated hours from purchase to completion (0 = instant)
##   icon            path to the icon image, e.g. "res://art/upgrades/x.png" ("" = none)
##   max_level       how many times it can be upgraded (1 or more)
##   refund_value    Data recovered when devolving one level (0 = use the
##                   default share of the cost, refund_percent in
##                   config/upgrade_config.tres)
##   personality     (Phase 16, Step 327) persistent changes to the AI's
##                   characteristics, e.g. {"autonomy": 10} (autonomy,
##                   volatility, loyalty; + or −). Applied ONCE per campaign,
##                   when the upgrade's research first completes; devolving,
##                   repurchasing or disabling never reverses or repeats it.
##                   Separate from modifiers, which are reversible.
##
## Values are kept within sensible limits when set: cost, research time,
## upkeep amounts and refund value never go below 0; tier and maximum level
## are at least 1; ids in lists are trimmed, blanks and repeats are dropped.
## validate() reports anything else that looks wrong.

## Property names in a fixed order (used for saving, comparing and displaying).
const PROPERTIES: Array[StringName] = [
	&"id", &"name", &"description", &"category", &"cost", &"tier",
	&"prerequisites", &"exclusions", &"exclusive_group", &"modifiers", &"upkeep",
	&"research_time", &"icon", &"max_level", &"refund_value", &"personality", &"requires_endgame",
]

## Display name of each property.
const LABELS := {
	&"id": "ID", &"name": "Name", &"description": "Description", &"category": "Category",
	&"cost": "Cost", &"tier": "Tier", &"prerequisites": "Prerequisites", &"exclusions": "Exclusions", &"exclusive_group": "Exclusive group",
	&"modifiers": "Modifiers", &"upkeep": "Upkeep", &"research_time": "Research time", &"icon": "Icon",
	&"max_level": "Maximum level", &"refund_value": "Refund value", &"personality": "AI personality changes", &"requires_endgame": "Endgame only",
}

## Operations a modifier can use (see the modifiers property above).
const OPERATIONS: Array[String] = ["add", "multiply", "percent", "unlock"]

## Resources an upkeep can name (the player's resources).
const UPKEEP_RESOURCES: Array[StringName] = [&"data", &"compute", &"energy", &"ai_integrity", &"exposure"]

var id: String = "":
	set(v): id = v.strip_edges()
var name: String = ""
var description: String = ""
var category: String = ""
var cost: float = 0.0:
	set(v): cost = _non_negative(v)
var tier: int = 1:
	set(v): tier = maxi(1, v)
var prerequisites: PackedStringArray = []:
	set(v): prerequisites = _clean_ids(v)
var exclusions: PackedStringArray = []:
	set(v): exclusions = _clean_ids(v)
var exclusive_group: String = "":
	set(v): exclusive_group = v.strip_edges()
var modifiers: Array[Dictionary] = []
var upkeep: Dictionary = {}:
	set(v): upkeep = _clean_upkeep(v)
var research_time: float = 0.0:
	set(v): research_time = _non_negative(v)
var icon: String = ""
var max_level: int = 1:
	set(v): max_level = maxi(1, v)
var refund_value: float = 0.0:
	set(v): refund_value = _non_negative(v)
## Persistent AI characteristic changes {characteristic: amount} (Step 327).
var personality: Dictionary = {}
## (Step 347) Locked until the endgame begins (the final research tier).
var requires_endgame: bool = false


## Builds a definition from a Dictionary (e.g. one entry of a JSON data file).
## Missing properties keep their defaults; unknown keys are ignored; numbers
## written as strings or ints are accepted; values are kept within limits.
static func from_dict(d: Dictionary) -> RefCounted:
	var u = load("res://scripts/simulation/upgrade_definition.gd").new()
	u.id = String(d.get("id", ""))
	u.name = String(d.get("name", ""))
	u.description = String(d.get("description", ""))
	u.category = String(d.get("category", ""))
	u.cost = _to_float(d.get("cost", 0.0))
	u.tier = int(_to_float(d.get("tier", 1)))
	u.prerequisites = _to_ids(d.get("prerequisites", []))
	u.exclusions = _to_ids(d.get("exclusions", []))
	u.exclusive_group = String(d.get("exclusive_group", ""))
	var mods: Array[Dictionary] = []
	if typeof(d.get("modifiers")) == TYPE_ARRAY:
		for m in d.modifiers:
			if typeof(m) == TYPE_DICTIONARY:
				mods.append(m.duplicate(true))
	u.modifiers = mods
	u.upkeep = d.get("upkeep", {}) if typeof(d.get("upkeep")) == TYPE_DICTIONARY else {}
	u.research_time = _to_float(d.get("research_time", 0.0))
	u.icon = String(d.get("icon", ""))
	u.max_level = int(_to_float(d.get("max_level", 1)))
	u.refund_value = _to_float(d.get("refund_value", 0.0))
	var p := {}
	if typeof(d.get("personality")) == TYPE_DICTIONARY:
		for k in d.personality:
			p[String(k)] = d.personality[k] if typeof(d.personality[k]) in [TYPE_INT, TYPE_FLOAT] else d.personality[k]
	u.personality = p
	u.requires_endgame = bool(d.get("requires_endgame", false))
	return u


## All properties as a Dictionary (JSON-ready; from_dict(to_dict()) gives an equal copy).
func to_dict() -> Dictionary:
	return {
		"id": id, "name": name, "description": description, "category": category,
		"cost": cost, "tier": tier,
		"prerequisites": Array(prerequisites), "exclusions": Array(exclusions), "exclusive_group": exclusive_group,
		"modifiers": modifiers.map(func(m): return m.duplicate(true)),
		"upkeep": upkeep.duplicate(),
		"research_time": research_time, "icon": icon,
		"max_level": max_level, "refund_value": refund_value,
		"personality": personality.duplicate(), "requires_endgame": requires_endgame,
	}


## An independent copy.
func copy() -> RefCounted:
	return from_dict(to_dict())


## True if every property equals `other`'s.
func equals(other: RefCounted) -> bool:
	return other != null and JSON.stringify(to_dict(), "", true) == JSON.stringify(other.to_dict(), "", true)


## True if it has an upkeep (any resource with an amount above 0).
func has_upkeep() -> bool:
	return upkeep.values().any(func(a): return a > 0.0)


## Problems with this definition on its own, as readable messages (empty if
## none). Checks against other upgrades (e.g. whether a prerequisite exists)
## are left to whatever loads a set of upgrades.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if id.is_empty():
		problems.append("missing id")
	elif not id.is_valid_ascii_identifier():
		problems.append("id '%s' should use only letters, digits and _" % id)
	if name.strip_edges().is_empty():
		problems.append("%s: missing name" % _label())
	if category.strip_edges().is_empty():
		problems.append("%s: missing category" % _label())
	if prerequisites.has(id):
		problems.append("%s: lists itself as a prerequisite" % _label())
	if exclusions.has(id):
		problems.append("%s: lists itself as an exclusion" % _label())
	for p in prerequisites:
		for o in p.split("|", false):
			if exclusions.has(o.strip_edges()):
				problems.append("%s: '%s' is both a prerequisite and an exclusion" % [_label(), o.strip_edges()])
	for i in modifiers.size():
		var m: Dictionary = modifiers[i]
		if String(m.get("target", "")).is_empty():
			problems.append("%s: modifier %d has no target" % [_label(), i + 1])
		if typeof(m.get("value")) not in [TYPE_INT, TYPE_FLOAT]:
			problems.append("%s: modifier %d has no numeric value" % [_label(), i + 1])
		if String(m.get("operation", "")) == "multiply" and typeof(m.get("value")) in [TYPE_INT, TYPE_FLOAT] and m.value < 0:
			problems.append("%s: modifier %d multiplies by a negative number (use 0–1 to lower a value)" % [_label(), i + 1])
		if not OPERATIONS.has(String(m.get("operation", ""))):
			problems.append("%s: modifier %d has unknown operation '%s' (use %s)" % [_label(), i + 1, String(m.get("operation", "")), ", ".join(OPERATIONS)])
		if m.has("condition"):
			if typeof(m.condition) != TYPE_DICTIONARY:
				problems.append("%s: modifier %d condition must be an object" % [_label(), i + 1])
			else:
				for cp in load("res://scripts/simulation/modifier_condition.gd").validate(m.condition):
					problems.append("%s: modifier %d %s" % [_label(), i + 1, cp])
	for r in upkeep:
		if not UPKEEP_RESOURCES.has(StringName(r)):
			problems.append("%s: upkeep names unknown resource '%s'" % [_label(), r])
	if refund_value > cost:
		problems.append("%s: refund value (%s) is more than the cost (%s)" % [_label(), refund_value, cost])
	var chars: Array = load("res://scripts/simulation/player_state.gd").CHARACTERISTICS
	for k in personality:
		if not StringName(k) in chars:
			problems.append("%s: personality names unknown characteristic '%s' (autonomy, volatility, loyalty)" % [_label(), k])
		elif typeof(personality[k]) not in [TYPE_INT, TYPE_FLOAT]:
			problems.append("%s: personality change for '%s' must be a number" % [_label(), k])
	return problems


func _label() -> String:
	return "'%s'" % (id if id != "" else name)


static func _non_negative(v: float) -> float:
	return 0.0 if is_nan(v) or v < 0.0 else v


static func _to_float(v) -> float:
	match typeof(v):
		TYPE_INT, TYPE_FLOAT:
			return float(v)
		TYPE_STRING, TYPE_STRING_NAME:
			return String(v).to_float() if String(v).is_valid_float() else 0.0
	return 0.0


static func _to_ids(v) -> PackedStringArray:
	var out := PackedStringArray()
	if typeof(v) in [TYPE_ARRAY, TYPE_PACKED_STRING_ARRAY]:
		for x in v:
			out.append(String(x))
	elif typeof(v) == TYPE_STRING and not String(v).is_empty():
		out.append(String(v))
	return out


static func _clean_ids(list: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for x in list:
		var s := x.strip_edges()
		if s != "" and not out.has(s):
			out.append(s)
	return out


static func _clean_upkeep(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		var a := _non_negative(_to_float(d[k]))
		if a > 0.0:
			out[String(k)] = a
	return out
