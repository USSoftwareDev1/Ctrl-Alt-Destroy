class_name StatusEffect
extends RefCounted
## One timed status effect currently active on one sector of one country
## (Phase 9). Pure simulation data, no interface code, and generic: what the
## effect does is in its definition (data/world/status_effects.json, looked up
## by effect_id); this only records which effect it is and how long it has
## left.
##
## Time is counted in simulation ticks (simulated hours): WorldState lowers
## remaining_ticks by 1 on every SimClock.sim_tick and removes the effect when
## it reaches 0. Paused = no ticks = effects don't run down.

## Which effect this is (an id from data/world/status_effects.json).
var effect_id: StringName = &""
## Simulation ticks left before the effect ends (never below 0).
var remaining_ticks: int = 0:
	set(v): remaining_ticks = maxi(v, 0)


func _init(id: StringName = &"", ticks: int = 0) -> void:
	effect_id = id
	remaining_ticks = ticks


## {"effect_id", "remaining_ticks"}; survives a JSON round trip.
func to_dict() -> Dictionary:
	return {"effect_id": String(effect_id), "remaining_ticks": remaining_ticks}


## Builds an effect from a Dictionary made by to_dict().
static func from_dict(d: Dictionary) -> RefCounted:
	return load("res://scripts/simulation/status_effect.gd").new(StringName(String(d.get("effect_id", ""))), int(d.get("remaining_ticks", 0)))


## An independent copy.
func copy() -> RefCounted:
	return from_dict(to_dict())


func equals(other: RefCounted) -> bool:
	return other != null and other.effect_id == effect_id and other.remaining_ticks == remaining_ticks
