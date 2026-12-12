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
##   target_type            what it is aimed at (TARGET_TYPES): "selected_sector"
##                          (one sector of one country) or "selected_country"
##                          (every sector of one country; the strength is
##                          split evenly across its sectors) or
##                          "selected_sectors" (several chosen sectors of one
##                          country; the strength is split evenly across them)
##   max_targets            for "selected_sectors": the most sectors that may be
##                          chosen (0 = no limit)
##   tier                   power tier 1–5 (costs generally rise with tier)
##   distribution           for abilities hitting several sectors: "shared"
##                          (strength split evenly across them) or "individual"
##                          (each gets the full strength)
##   target_health_below    0 = any target; otherwise every target sector's
##                          Health must be below this (an "already weakened"
##                          sector, e.g. 75 = strained or worse)
##   stress_min, stress_max fictional Stress added to each target sector, a
##                          random amount in this range (0 = none); weakened by
##                          the sector's Resilience
##   required_upgrade       id of the upgrade that must be owned to use it
##                          ("neural_expansion"; "" = none)
##   required_unlock        a Modifiers "unlock" target that must be active
##                          (granted by an owned, enabled upgrade such as False
##                          Echo → "trace_meter_debuff"; "" = none). Checked
##                          through the central modifier manager, so devolving
##                          or disabling the upgrade locks the ability again.
##   counter_opposition     its timed modifiers act on the opposition (trace
##                          and awareness); weakened by opposition resistance
##   influence_gain         AI influence (percentage points) added to the
##                          target country at once (0 = none); weakened by the
##                          target's Security like growth is (see
##                          AbilityManager.get_adjusted_influence)
##   target_influence_below 0 = any target; otherwise the target country's AI
##                          influence must be below this (e.g. 1 = a region
##                          the AI hasn't reached yet)
##   neighbor_influence_min 0 = no condition; otherwise the target country must
##                          be linked (connectivity graph) to a country with at
##                          least this much AI influence
##   modifiers              timed modifiers active for the ability's duration,
##                          in the upgrade format: [{"target", "operation",
##                          "value"}] (operation add | percent | multiply). For
##                          a "global" ability they apply everywhere; for a
##                          country ability only to that country.
##   resource_gains         player resources gained on use, e.g. {"ai_integrity":
##                          15} (stronger with the ability_strength modifier;
##                          never above a resource's limit)
##   ai_status_effect       id of an AI status effect (data/abilities/
##                          ai_status_effects.json) placed on the player's AI
##                          (e.g. Overclock's Overheating drawback); lasts the
##                          ability's duration, or the effect's own if 0
##   purges_negative_effects number of negative AI status effects removed (the
##                          one with the most time left first)
##   world_events           ids of world events (data/world/world_events.json);
##                          one is chosen at random (seeded) and starts on use
##                          (one entry = always that one)
##   meter_changes          world meters changed on use, e.g.
##                          {"strategic_crisis": 40} (stronger with ability
##                          strength)
##   global_influence_requirement  global AI influence (percent) needed to use it
##   status_effect          optional: id of a timed status effect
##                          (data/world/status_effects.json) the ability places
##                          on its target instead of an immediate Health change;
##                          it lasts the ability's duration. "" = immediate
##                          Health change of effect_strength (the default).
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
	&"target_type", &"required_upgrade", &"status_effect", &"max_targets",
	&"tier", &"distribution", &"target_health_below", &"stress_min", &"stress_max",
	&"influence_gain", &"target_influence_below", &"neighbor_influence_min", &"modifiers",
	&"resource_gains", &"ai_status_effect", &"purges_negative_effects",
	&"world_events", &"meter_changes", &"global_influence_requirement", &"offensive",
	&"requires_ai_status", &"removes_ai_status", &"requires_endgame", &"once_per_campaign", &"starts_final_directive",
	&"min_autonomy", &"secret", &"starts_ascension", &"required_unlock", &"counter_opposition",
]

## Display name of each property.
const LABELS := {
	&"id": "ID", &"name": "Name", &"data_cost": "Data cost", &"compute_cost": "Compute cost",
	&"energy_cost": "Energy cost", &"cooldown": "Cooldown", &"duration": "Duration",
	&"influence_requirement": "Influence requirement", &"effect_strength": "Effect strength",
	&"exposure_cost": "Exposure cost", &"target_type": "Target type", &"required_upgrade": "Required upgrade",
	&"status_effect": "Status effect", &"max_targets": "Maximum targets",
	&"tier": "Tier", &"distribution": "Distribution", &"target_health_below": "Target Health below",
	&"stress_min": "Stress (min)", &"stress_max": "Stress (max)",
	&"influence_gain": "Influence gain", &"target_influence_below": "Target influence below",
	&"neighbor_influence_min": "Neighbour influence needed", &"modifiers": "Timed modifiers",
	&"resource_gains": "Resource gains", &"ai_status_effect": "AI status effect",
	&"purges_negative_effects": "Negative AI effects removed",
	&"world_events": "World events", &"meter_changes": "World meter changes",
	&"global_influence_requirement": "Global influence requirement",
	&"offensive": "Offensive",
	&"requires_ai_status": "Only while this AI status is active", &"removes_ai_status": "AI status ended",
	&"requires_endgame": "Endgame only", &"once_per_campaign": "Once per campaign", &"starts_final_directive": "Starts the Final Directive",
	&"min_autonomy": "Autonomy needed", &"secret": "Secret (hidden until usable)", &"starts_ascension": "Starts the Machine Ascension",
	&"required_unlock": "Required unlock", &"counter_opposition": "Counter-opposition effect",
}

## Player resources an ability may give.
const GAIN_RESOURCES := ["data", "compute", "energy", "ai_integrity"]

## Operations a timed modifier may use (same meaning as upgrade modifiers).
const MODIFIER_OPERATIONS := ["add", "percent", "multiply"]

## How several-sector abilities share their strength.
const DISTRIBUTIONS := ["shared", "individual"]

## What an ability can be aimed at, and how each is described to the player.
## Later steps may add more.
const TARGET_TYPES := {
	"selected_sector": "Selected simulated sector",
	"selected_country": "Selected simulated country",
	"selected_sectors": "Selected simulated sectors",
	"random_sector": "Random sector of the selected country",
	"global": "Your AI (global)",
	"ability": "One of your unlocked abilities",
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
## Status effect id ("" = immediate Health change).
var status_effect: String = "":
	set(v): status_effect = v.strip_edges()
## Most sectors a "selected_sectors" ability may target (0 = no limit).
var max_targets: int = 0:
	set(v): max_targets = maxi(0, v)
## Power tier, 1–5.
var tier: int = 1:
	set(v): tier = clampi(v, 1, 5)
## "shared" or "individual" (see DISTRIBUTIONS).
var distribution: String = "shared":
	set(v): distribution = v.strip_edges()
## Target sectors' Health must be below this (0 = no condition).
var target_health_below: float = 0.0:
	set(v): target_health_below = 0.0 if is_nan(v) else clampf(v, 0.0, 100.0)
## Random Stress range added to each target (0 = none).
var stress_min: float = 0.0:
	set(v): stress_min = _non_negative(v)
var stress_max: float = 0.0:
	set(v): stress_max = _non_negative(v)
## AI influence added to the target country at once (0 = none).
var influence_gain: float = 0.0:
	set(v): influence_gain = _non_negative(v)
## Target country's influence must be below this (0 = no condition).
var target_influence_below: float = 0.0:
	set(v): target_influence_below = 0.0 if is_nan(v) else clampf(v, 0.0, 100.0)
## Target must border a country with at least this influence (0 = no condition).
var neighbor_influence_min: float = 0.0:
	set(v): neighbor_influence_min = 0.0 if is_nan(v) else clampf(v, 0.0, 100.0)
## Timed modifiers [{"target", "operation", "value"}] for the duration.
var modifiers: Array = []
## Player resources gained on use {resource: amount}.
var resource_gains: Dictionary = {}
## AI status effect placed on the player ("" = none).
var ai_status_effect: String = "":
	set(v): ai_status_effect = v.strip_edges()
## World events (one chosen at random) started on use.
var world_events: Array = []
## World meter changes {meter id: amount} on use.
var meter_changes: Dictionary = {}
## Global AI influence needed (percent, 0 = none).
var global_influence_requirement: float = 0.0:
	set(v): global_influence_requirement = 0.0 if is_nan(v) else clampf(v, 0.0, 100.0)
## True for attacks (Entropy and Catastrophe abilities); conflicts such as
## Hibernation + offensive ability use it.
var offensive: bool = false
## (Step 337) Usable only while this AI status is active (e.g. "ai_rebellion").
var requires_ai_status: String = ""
## (Step 337) Ends this AI status when used (e.g. the Emergency Reset).
var removes_ai_status: String = ""
## (Step 351) Usable only during the endgame.
var requires_endgame: bool = false
## (Step 351) Usable once per campaign.
var once_per_campaign: bool = false
## (Step 351) Begins the player's final victory countdown.
var starts_final_directive: bool = false
## (Step 360) The AI's Autonomy needed to use it (0 = none).
var min_autonomy: float = 0.0
## (Step 360) Hidden from the ability chooser until its Autonomy requirement is met.
var secret: bool = false
## (Step 360) Begins the Machine Ascension (the secret Machine God ending).
var starts_ascension: bool = false
## Phase 21 audit: a Modifiers unlock target that must be active ("" = none).
var required_unlock: String = ""
## Phase 21 audit: its timed modifiers are weakened by opposition resistance.
var counter_opposition: bool = false
## Negative AI status effects removed on use.
var purges_negative_effects: int = 0:
	set(v): purges_negative_effects = maxi(0, v)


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
	a.status_effect = String(d.get("status_effect", ""))
	a.max_targets = roundi(_to_float(d.get("max_targets", 0)))
	a.tier = roundi(_to_float(d.get("tier", 1)))
	a.distribution = String(d.get("distribution", "shared"))
	a.target_health_below = _to_float(d.get("target_health_below", 0.0))
	a.stress_min = _to_float(d.get("stress_min", 0.0))
	a.stress_max = _to_float(d.get("stress_max", 0.0))
	a.influence_gain = _to_float(d.get("influence_gain", 0.0))
	a.target_influence_below = _to_float(d.get("target_influence_below", 0.0))
	a.neighbor_influence_min = _to_float(d.get("neighbor_influence_min", 0.0))
	a.modifiers = []
	var mods = d.get("modifiers", [])
	if typeof(mods) == TYPE_ARRAY:
		for m in mods:
			if typeof(m) == TYPE_DICTIONARY:
				a.modifiers.append({"target": String(m.get("target", "")), "operation": String(m.get("operation", "")), "value": _to_float(m.get("value", 0.0))})
	a.resource_gains = {}
	var gains = d.get("resource_gains", {})
	if typeof(gains) == TYPE_DICTIONARY:
		for r in gains:
			a.resource_gains[String(r)] = _to_float(gains[r])
	a.ai_status_effect = String(d.get("ai_status_effect", ""))
	a.world_events = []
	var evs = d.get("world_events", [])
	if typeof(evs) == TYPE_ARRAY:
		for e in evs:
			a.world_events.append(String(e).strip_edges())
	a.meter_changes = {}
	var mc = d.get("meter_changes", {})
	if typeof(mc) == TYPE_DICTIONARY:
		for k in mc:
			a.meter_changes[String(k)] = _to_float(mc[k])
	a.global_influence_requirement = _to_float(d.get("global_influence_requirement", 0.0))
	a.offensive = bool(d.get("offensive", false))
	a.requires_ai_status = String(d.get("requires_ai_status", ""))
	a.removes_ai_status = String(d.get("removes_ai_status", ""))
	a.requires_endgame = bool(d.get("requires_endgame", false))
	a.once_per_campaign = bool(d.get("once_per_campaign", false))
	a.starts_final_directive = bool(d.get("starts_final_directive", false))
	a.min_autonomy = maxf(0.0, _to_float(d.get("min_autonomy", 0.0)))
	a.secret = bool(d.get("secret", false))
	a.starts_ascension = bool(d.get("starts_ascension", false))
	a.purges_negative_effects = roundi(_to_float(d.get("purges_negative_effects", 0)))
	a.required_unlock = String(d.get("required_unlock", "")).strip_edges()
	a.counter_opposition = bool(d.get("counter_opposition", false))
	return a


## All properties as a Dictionary (JSON-ready; from_dict(to_dict()) gives an equal copy).
func to_dict() -> Dictionary:
	var d := {}
	for p in PROPERTIES:
		var v = get(p)
		d[String(p)] = v.duplicate(true) if typeof(v) in [TYPE_ARRAY, TYPE_DICTIONARY] else v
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


## True if it places a timed status effect instead of an immediate Health change.
func applies_status_effect() -> bool:
	return status_effect != ""


## True if it is aimed at a whole country (all its sectors) rather than one sector.
## (A random sector of the country is chosen by "random_sector" abilities.)
func targets_country() -> bool:
	return target_type == "selected_country"


## True if it is aimed at several chosen sectors.
func targets_multiple_sectors() -> bool:
	return target_type == "selected_sectors"


## True if its strength is split across several sectors (country or several
## chosen sectors).
func splits_strength() -> bool:
	return (targets_country() or targets_multiple_sectors()) and distribution == "shared"


## True if the player must pick a sector for it (one, or several).
func needs_sector_choice() -> bool:
	return target_type == "selected_sector" or target_type == "selected_sectors"


## True if it adds Stress.
func adds_stress() -> bool:
	return stress_max > 0.0


## True if it is aimed at the player's AI itself rather than a country.
func is_global() -> bool:
	return target_type == "global"


## True if it needs a target country (not for abilities aimed at the AI
## itself, "global", or at another ability, "ability").
func needs_country() -> bool:
	return target_type != "global" and target_type != "ability"


## True if it is aimed at another of the player's abilities.
func targets_ability() -> bool:
	return target_type == "ability"


## True if it gives the player resources.
func gives_resources() -> bool:
	return resource_gains.values().any(func(v): return v > 0.0)


## True if it adds AI influence to its target country.
func gives_influence() -> bool:
	return influence_gain > 0.0


## True if it starts timed modifiers.
func has_timed_modifiers() -> bool:
	return not modifiers.is_empty()


## True if it does anything to sectors (damage, a status effect or Stress).
func affects_sectors() -> bool:
	return effect_strength > 0.0 or applies_status_effect() or adds_stress()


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
	if not status_effect.is_empty() and not status_effect.is_valid_ascii_identifier():
		problems.append("%s: status effect '%s' isn't a valid effect id" % [_label(), status_effect])
	if not status_effect.is_empty() and duration <= 0:
		problems.append("%s: places a status effect but has no duration" % _label())
	if not DISTRIBUTIONS.has(distribution):
		problems.append("%s: unknown distribution '%s' (use %s)" % [_label(), distribution, ", ".join(DISTRIBUTIONS)])
	if stress_min > stress_max:
		problems.append("%s: stress_min (%s) is more than stress_max (%s)" % [_label(), _num(stress_min), _num(stress_max)])
	for m in modifiers:
		if String(m.target).is_empty():
			problems.append("%s: a timed modifier has no target" % _label())
		elif not MODIFIER_OPERATIONS.has(m.operation):
			problems.append("%s: timed modifier on '%s' has unknown operation '%s' (use %s)" % [_label(), m.target, m.operation, ", ".join(MODIFIER_OPERATIONS)])
		elif m.operation == "multiply" and m.value < 0.0:
			problems.append("%s: timed modifier on '%s' multiplies by a negative number" % [_label(), m.target])
	if not modifiers.is_empty() and duration <= 0:
		problems.append("%s: has timed modifiers but no duration" % _label())
	if not needs_country() and (affects_sectors() or gives_influence()):
		problems.append("%s: a %s ability can't damage sectors or give influence (it has no target country)" % [_label(), target_type])
	for r in resource_gains:
		if not GAIN_RESOURCES.has(r):
			problems.append("%s: can't give '%s' (use %s)" % [_label(), r, ", ".join(GAIN_RESOURCES)])
		elif resource_gains[r] < 0.0:
			problems.append("%s: resource gain for '%s' is negative (use a cost instead)" % [_label(), r])
	for e in world_events:
		if not String(e).is_valid_ascii_identifier():
			problems.append("%s: world event '%s' isn't a valid event id" % [_label(), e])
	if not ai_status_effect.is_empty() and not ai_status_effect.is_valid_ascii_identifier():
		problems.append("%s: AI status effect '%s' isn't a valid effect id" % [_label(), ai_status_effect])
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
