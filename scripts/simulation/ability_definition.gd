class_name AbilityDefinition
extends RefCounted
## The definition of one active ability: an action the player can activate,
## costing resources and sometimes having a cooldown (Phase 10). Abilities
## are separate from upgrades: an upgrade is a permanent modification to the
## player's AI; an ability is something the player does.
##
## One reusable structure for every ability, so abilities are written as data
## (dictionaries / JSON), never as custom code. Pure simulation data, no
## interface code: it describes an ability; it doesn't activate it (the
## ability manager in later steps will).
##
## Properties (property name — purpose, with the Phase 10 example):
##   id                     unique internal identifier ("entropy_pulse")
##   name                   player-facing name ("Entropy Pulse")
##   data_cost              Data spent to activate (10)
##   compute_cost           Compute spent to activate (15)
##   energy_cost            Energy spent to activate (5)
##   cooldown               simulated hours before it can be used again (24; 0 = none)
##   duration               simulated hours its effect lasts (6; 0 = instant)
##   influence_requirement  AI influence (percent, 0–100) needed in the target
##                          country (25)
##   effect_strength        how strong its effect is (10)
##   exposure_cost          Exposure (percentage points) gained by using it (3)
##   target_type            what it is aimed at (TARGET_TYPES; "selected_sector")
##   required_upgrade       id of the upgrade that must be owned to use it
##                          ("neural_expansion"; "" = none)
##
## Values are kept within sensible limits when set: costs, cooldown, duration,
## effect strength and exposure cost never go below 0; the influence
## requirement stays within 0–100; ids are trimmed. validate() reports
## anything else that looks wrong. Checks against other data (e.g. whether
## the required upgrade exists) are left to whatever loads a set of abilities.

## Property names in a fixed order (used for saving, comparing and displaying).
const PROPERTIES: Array[StringName] = [
	&"id", &"name", &"data_cost", &"compute_cost", &"energy_cost", &"cooldown",
	&"duration", &"influence_requirement", &"effect_strength", &"exposure_cost",
	&"target_type", &"required_upgrade",
]

## Display name of each property.
const LABELS := {
	&"id": "ID", &"name": "Name", &"data_cost": "Data cost", &"compute_cost": "Compute cost",
	&"energy_cost": "Energy cost", &"cooldown": "Cooldown", &"duration": "Duration",
	&"influence_requirement": "Influence requirement", &"effect_strength": "Effect strength",
	&"exposure_cost": "Exposure cost", &"target_type": "Target type", &"required_upgrade": "Required upgrade",
}

## What an ability can be aimed at, and how each is described to the player.
## Later steps may add more.
const TARGET_TYPES := {
	"selected_sector": "Selected simulated sector",
}

var id: String = "":
	set(v): id = v.strip_edges()
var name: String = ""
var data_cost: float = 0.0:
	set(v): data_cost = _non_negative(v)
var compute_cost: float = 0.0:
	set(v): compute_cost = _non_negative(v)
var energy_cost: float = 0.0:
	set(v): energy_cost = _non_negative(v)
## Simulated hours (whole sim ticks).
var cooldown: int = 0:
	set(v): cooldown = maxi(0, v)
## Simulated hours (whole sim ticks).
var duration: int = 0:
	set(v): duration = maxi(0, v)
## Percent, 0–100.
var influence_requirement: float = 0.0:
	set(v): influence_requirement = 0.0 if is_nan(v) else clampf(v, 0.0, 100.0)
var effect_strength: float = 0.0:
	set(v): effect_strength = _non_negative(v)
var exposure_cost: float = 0.0:
	set(v): exposure_cost = _non_negative(v)
var target_type: String = "selected_sector":
	set(v): target_type = v.strip_edges()
var required_upgrade: String = "":
	set(v): required_upgrade = v.strip_edges()


## Builds a definition from a Dictionary (e.g. one entry of a JSON data file).
## Missing properties keep their defaults; unknown keys are ignored; numbers
## written as strings or ints are accepted; values are kept within limits.
static func from_dict(d: Dictionary) -> RefCounted:
	var a = load("res://scripts/simulation/ability_definition.gd").new()
	a.id = String(d.get("id", ""))
	a.name = String(d.get("name", ""))
	a.data_cost = _to_float(d.get("data_cost", 0.0))
	a.compute_cost = _to_float(d.get("compute_cost", 0.0))
	a.energy_cost = _to_float(d.get("energy_cost", 0.0))
	a.cooldown = roundi(_to_float(d.get("cooldown", 0)))
	a.duration = roundi(_to_float(d.get("duration", 0)))
	a.influence_requirement = _to_float(d.get("influence_requirement", 0.0))
	a.effect_strength = _to_float(d.get("effect_strength", 0.0))
	a.exposure_cost = _to_float(d.get("exposure_cost", 0.0))
	a.target_type = String(d.get("target_type", "selected_sector"))
	a.required_upgrade = String(d.get("required_upgrade", ""))
	return a


## All properties as a Dictionary (JSON-ready; from_dict(to_dict()) gives an equal copy).
func to_dict() -> Dictionary:
	var d := {}
	for p in PROPERTIES:
		d[String(p)] = get(p)
	return d


## An independent copy.
func copy() -> RefCounted:
	return from_dict(to_dict())


## True if every property equals `other`'s.
func equals(other: RefCounted) -> bool:
	return other != null and JSON.stringify(to_dict(), "", true) == JSON.stringify(other.to_dict(), "", true)


## The resources it costs to activate: {"data": …, "compute": …, "energy": …}
## (player resource names).
func get_costs() -> Dictionary:
	return {"data": data_cost, "compute": compute_cost, "energy": energy_cost}


## True if it has a cooldown.
func has_cooldown() -> bool:
	return cooldown > 0


## Player-facing description of its target type ("" if unknown).
func get_target_description() -> String:
	return TARGET_TYPES.get(target_type, "")


## Problems with this definition on its own, as readable messages (empty if none).
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if id.is_empty():
		problems.append("missing id")
	elif not id.is_valid_ascii_identifier():
		problems.append("id '%s' should use only letters, digits and _" % id)
	if name.strip_edges().is_empty():
		problems.append("%s: missing name" % _label())
	if not TARGET_TYPES.has(target_type):
		problems.append("%s: unknown target type '%s' (use %s)" % [_label(), target_type, ", ".join(TARGET_TYPES.keys())])
	if not required_upgrade.is_empty() and not required_upgrade.is_valid_ascii_identifier():
		problems.append("%s: required upgrade '%s' isn't a valid upgrade id" % [_label(), required_upgrade])
	if exposure_cost > 100.0:
		problems.append("%s: exposure cost %s is more than 100%%" % [_label(), _num(exposure_cost)])
	return problems


func _label() -> String:
	return "'%s'" % (id if id != "" else name)


## "10" for whole numbers, "2.5" otherwise.
static func _num(v: float) -> String:
	return str(int(v)) if v == roundf(v) else str(v)


static func _non_negative(v: float) -> float:
	return 0.0 if is_nan(v) or v < 0.0 else v


static func _to_float(v) -> float:
	match typeof(v):
		TYPE_INT, TYPE_FLOAT:
			return float(v)
		TYPE_STRING, TYPE_STRING_NAME:
			var s := String(v).strip_edges()
			return s.to_float() if s.is_valid_float() else 0.0
	return 0.0
