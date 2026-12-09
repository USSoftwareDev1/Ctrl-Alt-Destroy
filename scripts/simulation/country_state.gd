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
##
## Besides the fourteen attributes, each country has its Crisis Pressure
## (crisis_pressure, 0–100, Phase 14): how much fictional crisis stress the
## country is under. It is not one of the generated attributes; it starts at
## start_crisis_pressure (config/crisis_config.tres) in every new world and is
## saved, copied and compared with the country.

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

## Crisis Pressure, 0–100 (clamped; see the header).
var crisis_pressure: float = 0.0:
	set(v): crisis_pressure = _clamp(v)
## Regional crisis stage (0 Stable … 5 Collapsed, data/world/crisis_stages.json),
## set by WorldState from the Crisis Pressure; saved with the country.
var crisis_stage: int = 0:
	set(v): crisis_stage = maxi(0, v)
## Simulated hours in a row its Crisis Pressure has been at or above the
## sustained-crisis threshold (0 below it); saved with the country.
var crisis_hours: int = 0:
	set(v): crisis_hours = maxi(0, v)
## The stability (social stability) the country was generated with: what it
## recovers toward when its Crisis Pressure is low; saved with the country.
var stability_baseline: float = 0.0:
	set(v): stability_baseline = _clamp(v)
## Simulated hours in a row the country has been in the Collapsed stage (0 when
## it isn't); saved with the country.
var collapse_hours: int = 0:
	set(v): collapse_hours = maxi(0, v)
## True once the country has stayed Collapsed for permanent_collapse_hours
## (config/crisis_config.tres): it is considered permanently collapsed. Set by
## WorldState only; never cleared during a campaign; saved with the country.
var permanently_collapsed: bool = false
## Simulated hours since any of its sectors last lost Health; saved.
var quiet_hours: int = 0:
	set(v): quiet_hours = maxi(0, v)
## The Recovering status (Step 283): set and cleared by WorldState. A status
## alongside crisis_stage, not a crisis stage of its own; saved.
var recovering: bool = false
## Gameplay statuses from data/rules/status_interactions.json (Step 286:
## "volatile"), set and cleared by WorldState.set_country_status, each at most
## once, kept sorted. Statuses sit alongside the crisis stage; saved.
var statuses := PackedStringArray()
## Hours left on each instance of each status (status id -> Array of int,
## one per stacked instance, at least 1 while active; Step 292). An instance
## expires when its hours run out, the status when its last instance does; saved.
var status_hours := {}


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
	d["crisis_pressure"] = crisis_pressure
	d["crisis_stage"] = crisis_stage
	d["crisis_hours"] = crisis_hours
	d["stability_baseline"] = stability_baseline
	d["collapse_hours"] = collapse_hours
	d["permanently_collapsed"] = permanently_collapsed
	d["quiet_hours"] = quiet_hours
	d["recovering"] = recovering
	d["statuses"] = Array(statuses)
	d["status_hours"] = status_hours.duplicate(true)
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
	if d.has("crisis_pressure"):
		s.crisis_pressure = float(d.crisis_pressure)
	if d.has("crisis_stage"):
		s.crisis_stage = int(d.crisis_stage)
	if d.has("crisis_hours"):
		s.crisis_hours = int(d.crisis_hours)
	if d.has("stability_baseline"):
		s.stability_baseline = float(d.stability_baseline)
	if d.has("collapse_hours"):
		s.collapse_hours = int(d.collapse_hours)
	if d.has("permanently_collapsed"):
		s.permanently_collapsed = bool(d.permanently_collapsed)
	if d.has("quiet_hours"):
		s.quiet_hours = int(d.quiet_hours)
	if d.has("recovering"):
		s.recovering = bool(d.recovering)
	if typeof(d.get("statuses")) == TYPE_ARRAY:
		var st := PackedStringArray()
		for x in d.statuses:
			if not str(x) in st:
				st.append(str(x))
		st.sort()
		s.statuses = st
	if typeof(d.get("status_hours")) == TYPE_DICTIONARY:
		for k in d.status_hours:
			if str(k) in s.statuses:
				var v = d.status_hours[k]
				var inst := []
				for h in (v if v is Array else [v]):   # a single number = one instance (saves before Step 292)
					inst.append(maxi(1, int(h)))
				s.status_hours[str(k)] = inst if not inst.is_empty() else [1]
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
	if crisis_pressure != other.crisis_pressure or crisis_stage != other.crisis_stage or crisis_hours != other.crisis_hours or stability_baseline != other.stability_baseline or collapse_hours != other.collapse_hours or permanently_collapsed != other.permanently_collapsed or quiet_hours != other.quiet_hours or recovering != other.recovering or statuses != other.statuses or status_hours != other.status_hours:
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
