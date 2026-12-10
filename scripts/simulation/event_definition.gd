class_name EventDefinition
extends RefCounted
## The definition of one random event (Phase 15, Step 294): something that can
## happen in the world independently of direct player input. Some help the
## player, some help the opposition, some complicate things for both.
##
## One reusable structure for every event, so events are written as data
## (dictionaries / JSON), never as custom code. Pure simulation data, no
## interface code: it describes an event; it doesn't roll, start or apply it
## (later Phase 15 steps will).
##
## Properties:
##   name         player-facing name
##   description  one line explaining what happens
##   probability  chance (0–1) that the event happens when it is checked;
##                kept within 0–1
##   conditions   what must hold for the event to be possible: a list of
##                condition entries (dictionaries). Their format and how they
##                are checked come in a later step; this structure only keeps
##                them.
##   duration     simulated hours the event lasts (0 = instant); never below 0
##   effects      what the event does: a list of effect entries (dictionaries).
##                Their format and how they apply come in a later step.
##   cooldown_days  (Step 296) simulated days after it occurs during which it
##                can't occur again; -1 (the default) = use the event list's
##                default_cooldown_days; 0 = no cooldown
##   scope        (Step 297) "global" (the default: the event happens once, to
##                the whole world), "country" (a regional event: each
##                eligible country rolls for it separately) or (Step 298)
##                "continent" (each eligible continent rolls once; a hit
##                affects every eligible country on it)
##   max_occurrences_per_day  (Step 297) for a country event: the most
##                countries it can occur in on one day (default 3); for a
##                continent event the most continents (default 1); at least 1
##   crisis_modifiers  (Step 299) true (default): the countries'
##                event_probability modifiers (e.g. Emergency +50%) scale its
##                chance; false: a fixed probability (e.g. an independent
##                scientific breakthrough)
##   effects entries (Step 299): modifiers in the upgrade format {"target",
##                "operation" (add | percent | multiply), "value", "scope"}
##                applied through the central modifier manager for the
##                event's duration; scope "world" = one world-wide modifier,
##                applied exactly once; "country" = one per affected country.
##                Without a scope: "world" for a global event, "country"
##                otherwise. Duration 0 registers no lasting modifier.
##   options      (Step 300) [] = no decision; otherwise exactly two choices the
##                player must pick between, each {"label", "description",
##                "effects" (same format as effects), "resources" (player
##                resource changes, e.g. {"data": -20, "exposure": 5})}. A
##                choice event applies nothing when it occurs: its own effects
##                and the chosen option's apply when the player decides.

const PROPERTIES: Array[StringName] = [&"name", &"description", &"probability", &"conditions", &"duration", &"effects", &"cooldown_days", &"scope", &"max_occurrences_per_day", &"crisis_modifiers", &"options"]
## Where an effect entry applies (Step 299).
const EFFECT_SCOPES := ["world", "country"]
## Where an event happens (Step 297).
const SCOPES := ["global", "country", "continent"]
## max_occurrences_per_day when the data doesn't set it, by scope.
const DEFAULT_MAX_OCCURRENCES := {"global": 3, "country": 3, "continent": 1}

var name: String = ""
var description: String = ""
var probability: float = 0.0:
	set(v): probability = clampf(v, 0.0, 1.0) if is_finite(v) else 0.0
var conditions: Array = []
var duration: int = 0:
	set(v): duration = maxi(0, v)
var effects: Array = []
var cooldown_days: int = -1:
	set(v): cooldown_days = maxi(-1, v)
var scope: String = "global"
var max_occurrences_per_day: int = 3:
	set(v): max_occurrences_per_day = maxi(1, v)
var crisis_modifiers: bool = true
var options: Array = []


## Builds a definition from a Dictionary (e.g. one entry of a JSON file).
## Missing properties keep their defaults; unknown keys are ignored. Condition
## and effect entries are deep-copied; anything that isn't a dictionary is
## skipped.
static func from_dict(d: Dictionary) -> RefCounted:
	var e = load("res://scripts/simulation/event_definition.gd").new()
	e.name = String(d.get("name", ""))
	e.description = String(d.get("description", ""))
	e.probability = _to_float(d.get("probability", 0.0))
	e.conditions = _dict_list(d.get("conditions", []))
	e.duration = roundi(_to_float(d.get("duration", 0)))
	e.effects = _dict_list(d.get("effects", []))
	e.cooldown_days = roundi(_to_float(d.get("cooldown_days", -1)))
	e.scope = String(d.get("scope", "global"))
	e.crisis_modifiers = bool(d.get("crisis_modifiers", true))
	e.options = []
	for o in _dict_list(d.get("options", [])):
		e.options.append({"label": String(o.get("label", "")), "description": String(o.get("description", "")),
			"effects": _dict_list(o.get("effects", [])), "resources": (o.get("resources", {}) as Dictionary).duplicate() if o.get("resources", {}) is Dictionary else {}})
	e.max_occurrences_per_day = roundi(_to_float(d.get("max_occurrences_per_day", DEFAULT_MAX_OCCURRENCES.get(e.scope, 3))))
	return e


## All properties as a Dictionary (deep copies), the inverse of from_dict().
func to_dict() -> Dictionary:
	return {"name": name, "description": description, "probability": probability,
		"conditions": conditions.duplicate(true), "duration": duration, "effects": effects.duplicate(true), "cooldown_days": cooldown_days,
		"scope": scope, "max_occurrences_per_day": max_occurrences_per_day, "crisis_modifiers": crisis_modifiers, "options": options.duplicate(true)}


func copy() -> RefCounted:
	return from_dict(to_dict())


func equals(other: RefCounted) -> bool:
	return other != null and other.has_method("to_dict") and other.to_dict() == to_dict()


## Problems that make the definition unusable ([] = fine): a missing name or
## an unknown scope. (Numbers are kept in range by their setters.)
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if name.strip_edges() == "":
		out.append("an event has no name")
	if not scope in SCOPES:
		out.append("event \"%s\": unknown scope \"%s\" (global, country or continent)" % [name, scope])
	if not options.is_empty() and options.size() != 2:
		out.append("event \"%s\": a choice event needs exactly 2 options, has %d" % [name, options.size()])
	for o in options:
		if String(o.label).strip_edges() == "":
			out.append("event \"%s\": an option has no label" % name)
		for r in o.resources:
			if not StringName(r) in load("res://scripts/simulation/player_state.gd").RESOURCES:
				out.append("event \"%s\": option \"%s\" changes unknown resource \"%s\"" % [name, o.label, r])
	var all_effects: Array = effects.duplicate()
	for o in options:
		all_effects.append_array(o.effects)
	for f in all_effects:
		if not String(f.get("operation", "")) in ["add", "percent", "multiply"]:
			out.append("event \"%s\": effect on \"%s\" has unknown operation \"%s\"" % [name, f.get("target", ""), f.get("operation", "")])
		if f.has("scope") and not String(f.scope) in EFFECT_SCOPES:
			out.append("event \"%s\": effect on \"%s\" has unknown scope \"%s\" (world or country)" % [name, f.get("target", ""), f.scope])
	return out


## An effect entry's scope: its own, or "world" for a global event and
## "country" otherwise (Step 299).
func is_choice() -> bool:
	return not options.is_empty()


func get_effect_scope(effect: Dictionary) -> String:
	return String(effect.get("scope", "world" if scope == "global" else "country"))


static func _to_float(v) -> float:
	if v is float or v is int:
		return float(v)
	if v is String and v.is_valid_float():
		return v.to_float()
	return 0.0


static func _dict_list(v) -> Array:
	var out := []
	if typeof(v) == TYPE_ARRAY:
		for x in v:
			if typeof(x) == TYPE_DICTIONARY:
				out.append(x.duplicate(true))
	return out
