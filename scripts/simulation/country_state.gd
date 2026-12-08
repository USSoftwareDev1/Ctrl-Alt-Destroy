class_name CountryState
extends RefCounted
## Simulation state of one map country: its fourteen normalized gameplay
## attributes.
##
## Pure simulation data, no interface code. Every attribute is a number from
## MIN_VALUE to MAX_VALUE (0 to 100); values outside that range are clamped
## when set. All values start at 0 — later steps fill them in from fictional
## archetypes. Nothing here uses real-world information.
##
## Attributes (property name — gameplay purpose):
##   population_weight          contribution to global statistics
##   digitalization             potential for fictional AI influence
##   security                   resistance to player influence
##   infrastructure_health      condition of simulated essential services:
##                              DERIVED, always the weighted average of the
##                              country's 12 sectors' Health (kept up to date
##                              by WorldState; not generated, can't be changed
##                              directly)
##   economic_health            available economic resilience
##   social_stability           ability to withstand fictional crises
##   government_capacity        strength of local opposition
##   research_capacity          contribution to counter-AI research
##   international_cooperation  ability to receive simulated assistance
##   recovery_capacity          speed of repairing damage
##   ai_influence               percentage of regional control
##   alert_level                local awareness of the player
##   adaptation                 resistance to repeated player actions
##   offline_resilience         ability to remain functional without digital systems

const MIN_VALUE := 0.0
## Attributes whose value is worked out from other simulation state instead
## of being generated or changed directly (see WorldState). Still saved,
## compared and displayed like the others.
const DERIVED_ATTRIBUTES: Array[StringName] = [&"infrastructure_health"]
const MAX_VALUE := 100.0

## The fourteen attribute property names, in a fixed order (used for saving,
## comparing and displaying).
const ATTRIBUTES: Array[StringName] = [
	&"population_weight",
	&"digitalization",
	&"security",
	&"infrastructure_health",
	&"economic_health",
	&"social_stability",
	&"government_capacity",
	&"research_capacity",
	&"international_cooperation",
	&"recovery_capacity",
	&"ai_influence",
	&"alert_level",
	&"adaptation",
	&"offline_resilience",
]

## Display name of each attribute.
const LABELS := {
	&"population_weight": "Population weight",
	&"digitalization": "Digitalization",
	&"security": "Security",
	&"infrastructure_health": "Infrastructure health",
	&"economic_health": "Economic health",
	&"social_stability": "Social stability",
	&"government_capacity": "Government capacity",
	&"research_capacity": "Research capacity",
	&"international_cooperation": "International cooperation",
	&"recovery_capacity": "Recovery capacity",
	&"ai_influence": "AI influence",
	&"alert_level": "Alert level",
	&"adaptation": "Adaptation",
	&"offline_resilience": "Offline resilience",
}

## Identifier of the map country this state belongs to (e.g. "USA", "CENTAM").
var country_id: String = ""

var population_weight: float = 0.0:
	set(v): population_weight = _clamp(v)
var digitalization: float = 0.0:
	set(v): digitalization = _clamp(v)
var security: float = 0.0:
	set(v): security = _clamp(v)
var infrastructure_health: float = 0.0:
	set(v): infrastructure_health = _clamp(v)
var economic_health: float = 0.0:
	set(v): economic_health = _clamp(v)
var social_stability: float = 0.0:
	set(v): social_stability = _clamp(v)
var government_capacity: float = 0.0:
	set(v): government_capacity = _clamp(v)
var research_capacity: float = 0.0:
	set(v): research_capacity = _clamp(v)
var international_cooperation: float = 0.0:
	set(v): international_cooperation = _clamp(v)
var recovery_capacity: float = 0.0:
	set(v): recovery_capacity = _clamp(v)
var ai_influence: float = 0.0:
	set(v): ai_influence = _clamp(v)
var alert_level: float = 0.0:
	set(v): alert_level = _clamp(v)
var adaptation: float = 0.0:
	set(v): adaptation = _clamp(v)
var offline_resilience: float = 0.0:
	set(v): offline_resilience = _clamp(v)


## This country's fictional infrastructure sectors: sector id -> SectorState.
## Each country owns its own SectorState objects (never shared). Filled by
## WorldState from data/world/sectors.json.
var sectors := {}


func _init(id: String = "") -> void:
	country_id = id


## Adds (or replaces) a sector, keyed by its sector_id.
func add_sector(sector: RefCounted) -> void:
	sectors[sector.sector_id] = sector


## The sector with this id, or null.
func get_sector(sector_id: StringName) -> RefCounted:
	return sectors.get(sector_id)


## Ids of this country's sectors, in the order they were added.
func get_sector_ids() -> Array:
	return sectors.keys()


## True if `attribute` is one of the fourteen attribute names.
static func is_attribute(attribute: StringName) -> bool:
	return ATTRIBUTES.has(attribute)


## Reads an attribute by name. Unknown names report an error and return 0.
func get_value(attribute: StringName) -> float:
	if not is_attribute(attribute):
		push_error("CountryState: unknown attribute '%s'" % attribute)
		return 0.0
	return get(attribute)


## Sets an attribute by name (clamped to 0–100). Unknown names report an error.
func set_value(attribute: StringName, value: float) -> void:
	if not is_attribute(attribute):
		push_error("CountryState: unknown attribute '%s'" % attribute)
		return
	set(attribute, value)


## Adds `amount` to an attribute (clamped to 0–100) and returns the new value.
func change_value(attribute: StringName, amount: float) -> float:
	set_value(attribute, get_value(attribute) + amount)
	return get_value(attribute)


## All values as a Dictionary {"country_id": ..., attribute: value, ...,
## "sectors": [sector dicts]} ("sectors" only when the country has any).
func to_dict() -> Dictionary:
	var d := {"country_id": country_id}
	for a in ATTRIBUTES:
		d[String(a)] = get(a)
	if not sectors.is_empty():
		d["sectors"] = sectors.values().map(func(s): return s.to_dict())
	return d


## Builds a state from a Dictionary made by to_dict(). Missing attributes stay 0;
## unknown keys are ignored; values are clamped.
static func from_dict(d: Dictionary) -> RefCounted:
	var s = load("res://scripts/simulation/country_state.gd").new(String(d.get("country_id", "")))
	for a in ATTRIBUTES:
		if d.has(String(a)):
			s.set(a, float(d[String(a)]))
	if typeof(d.get("sectors")) == TYPE_ARRAY:
		var sector_script = load("res://scripts/simulation/sector_state.gd")
		for sd in d.sectors:
			s.add_sector(sector_script.from_dict(sd))
	return s


## An independent copy of this state.
func copy() -> RefCounted:
	return from_dict(to_dict())


## True if every attribute (and the id) is exactly equal to `other`'s.
func equals(other: RefCounted) -> bool:
	if other == null or other.country_id != country_id:
		return false
	for a in ATTRIBUTES:
		if get(a) != other.get(a):
			return false
	if sectors.keys() != other.sectors.keys():
		return false
	for k in sectors:
		if not sectors[k].equals(other.sectors[k]):
			return false
	return true


static func _clamp(v: float) -> float:
	if is_nan(v):
		return MIN_VALUE
	return clampf(v, MIN_VALUE, MAX_VALUE)
