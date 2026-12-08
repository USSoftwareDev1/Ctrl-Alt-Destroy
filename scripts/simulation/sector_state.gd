class_name SectorState
extends RefCounted
## Simulation state of one fictional infrastructure sector in one country
## (Power, Water, Communications, … — Phase 9).
##
## Pure simulation data, no interface code, and generic: the same class is
## used for every sector; sector_id says which one it is. Sectors are entirely
## fictional numbers designed for gameplay, not models of real infrastructure.
##
## Values (each listed in FIELDS, so to_dict / from_dict / copy / equals
## include it automatically; later steps add more):
##   health   current operational condition, 0–100 (clamped; an invalid number
##            becomes 0). Starts at the sector's start_health in
##            data/world/sectors.json (set by WorldState).
##   resilience  how much of every incoming negative effect the sector shrugs
##            off, 0–100 = percent (clamped; an invalid number becomes 0).
##            A −10 hit with resilience 20 lands as −8; 100 = immune.
##            Positive changes (e.g. recovery) are not affected. Starts at the
##            sector's start_resilience in data/world/sectors.json.
##
## Adaptation (kept per effect, in daptation): how used the sector has become
## to one particular status effect, 0–100. The first time an effect is placed
## on the sector it is only recorded (0); every repeat of the same effect
## raises that effect's Adaptation by the sector's adaptation_per_repeat
## (data/world/sectors.json), up to 100. Other effects keep their own values.
## While the sector is left alone (no effects active on it) every value fades
## by adaptation_decay_per_tick each simulated hour, down to 0 (the effect stays
## recorded). Managed by WorldState (apply_status_effect, decay_adaptation).

##
## Status (not stored: always worked out from health, so it can never
## disagree with it): the first entry of status_thresholds (highest
## min_health first) whose min_health the Health reaches. With the default
## thresholds at 75, 50 and 25:
##   Health ≥ 75 operational · 50–74.99 strained · 25–49.99 critical ·
##   below 25 collapsed.
## WorldState gives every sector the thresholds from data/world/sectors.json.

## Status thresholds used until WorldState hands over the ones from the data
## file (highest min_health first).
const DEFAULT_STATUS_THRESHOLDS := [
	{"status": &"operational", "name": "Operational", "min_health": 75.0},
	{"status": &"strained", "name": "Strained", "min_health": 50.0},
	{"status": &"critical", "name": "Critical", "min_health": 25.0},
	{"status": &"collapsed", "name": "Collapsed", "min_health": 0.0},
]

## Value property names, in a fixed order (used for saving, comparing and
## displaying).
const FIELDS: Array[StringName] = [&"health", &"resilience", &"stress"]

## Status while a status effect disables the sector (overrides the Health-based
## status; Health itself is unchanged).
const DISABLED_STATUS := &"disabled"
const DISABLED_NAME := "Disabled"

const STATUS_EFFECT := preload("res://scripts/simulation/status_effect.gd")

const MIN_VALUE := 0.0
const MAX_VALUE := 100.0

## Which sector this is (an id from the sector list, e.g. &"power").
var sector_id: StringName = &""
## Current operational condition (0–100).
var health: float = 0.0:
	set(v): health = MIN_VALUE if is_nan(v) else clampf(v, MIN_VALUE, MAX_VALUE)
## Percent of incoming negative effects absorbed (0–100).
var resilience: float = 0.0:
	set(v): resilience = MIN_VALUE if is_nan(v) else clampf(v, MIN_VALUE, MAX_VALUE)
## Accumulated fictional Stress, 0–100: slows recovery (recovery × (1 − Stress/100))
## and fades each tick by the sector's stress_decay_per_tick. Saved.
var stress: float = 0.0:
	set(v): stress = MIN_VALUE if is_nan(v) else clampf(v, MIN_VALUE, MAX_VALUE)
## Worked out from active status effects by WorldState (not saved):
## total Resilience change from effects (e.g. Fracture −15) …
var resilience_bonus: float = 0.0
## … and whether an effect disables the sector (e.g. Blackout).
var disabled := false
## Timed status effects currently on this sector (StatusEffect objects, in
## the order they were placed). Managed by WorldState (apply_status_effect,
## remove_status_effect, and the countdown on every sim tick). Saved, copied
## and compared with the sector.
var active_effects: Array = []
## Adaptation per status effect ever placed on this sector: effect id ->
## 0–100. Read with get_adaptation(). Saved, copied and compared.
var adaptation: Dictionary = {}

## Thresholds that turn Health into a Status: [{"status", "name",
## "min_health"}], highest min_health first. Shared, read-only.
var status_thresholds: Array = DEFAULT_STATUS_THRESHOLDS
## Current status id (&"operational", &"strained", &"critical", &"collapsed"
## with the default thresholds). Read-only, worked out from health.
var status: StringName:
	get: return DISABLED_STATUS if disabled else _status_entry().get("status", &"")


## This sector's Adaptation to one status effect (0 if never placed).
func get_adaptation(effect_id: StringName) -> float:
	return adaptation.get(effect_id, 0.0)


## True if the effect has been placed on this sector before.
func has_seen_effect(effect_id: StringName) -> bool:
	return adaptation.has(effect_id)


## Sets the Adaptation to one effect (kept within 0–100; an invalid number
## becomes 0).
func set_adaptation(effect_id: StringName, value: float) -> void:
	adaptation[effect_id] = MIN_VALUE if is_nan(value) else clampf(value, MIN_VALUE, MAX_VALUE)


## Display name of the current status ("Operational", …).
func get_status_name() -> String:
	return DISABLED_NAME if disabled else _status_entry().get("name", "")


func _status_entry() -> Dictionary:
	for t in status_thresholds:
		if health >= t.min_health:
			return t
	return status_thresholds.back() if not status_thresholds.is_empty() else {}


func _init(id: StringName = &"") -> void:
	sector_id = id


## The strength an effect of `amount` actually has on this sector:
## negative amounts are reduced by resilience percent; zero and positive
## amounts pass unchanged.
func apply_resilience(amount: float) -> float:
	if amount >= 0.0:
		return amount
	return amount * (1.0 - get_effective_resilience() / MAX_VALUE)


## Resilience after status effects (resilience + resilience_bonus), 0–100.
## This is what weakens incoming negative effects.
func get_effective_resilience() -> float:
	return clampf(resilience + resilience_bonus, MIN_VALUE, MAX_VALUE)


## All values as a Dictionary {"sector_id": …, field: value, …}; survives a
## JSON round trip.
func to_dict() -> Dictionary:
	var d := {"sector_id": String(sector_id)}
	for f in FIELDS:
		d[String(f)] = get(f)
	if not active_effects.is_empty():
		d["active_effects"] = active_effects.map(func(e): return e.to_dict())
	if not adaptation.is_empty():
		var ad := {}
		for k in adaptation:
			ad[String(k)] = adaptation[k]
		d["adaptation"] = ad
	return d


## Builds a state from a Dictionary made by to_dict(). Missing values keep
## their defaults; unknown keys are ignored.
static func from_dict(d: Dictionary) -> RefCounted:
	var s = load("res://scripts/simulation/sector_state.gd").new(StringName(String(d.get("sector_id", ""))))
	for f in FIELDS:
		if d.has(String(f)):
			s.set(f, float(d[String(f)]))
	if typeof(d.get("active_effects")) == TYPE_ARRAY:
		for e in d.active_effects:
			if typeof(e) == TYPE_DICTIONARY:
				s.active_effects.append(STATUS_EFFECT.from_dict(e))
	if typeof(d.get("adaptation")) == TYPE_DICTIONARY:
		for k in d.adaptation:
			s.set_adaptation(StringName(String(k)), float(d.adaptation[k]))
	return s


## An independent copy of this state.
func copy() -> RefCounted:
	var c = from_dict(to_dict())
	c.status_thresholds = status_thresholds
	c.resilience_bonus = resilience_bonus
	c.disabled = disabled
	return c


## True if `other` is the same sector with exactly the same values.
func equals(other: RefCounted) -> bool:
	if other == null or other.sector_id != sector_id:
		return false
	for f in FIELDS:
		if get(f) != other.get(f):
			return false
	if active_effects.size() != other.active_effects.size():
		return false
	for i in active_effects.size():
		if not active_effects[i].equals(other.active_effects[i]):
			return false
	return adaptation == other.adaptation
