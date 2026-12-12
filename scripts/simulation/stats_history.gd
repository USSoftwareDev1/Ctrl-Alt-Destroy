extends Node
## Campaign statistics history (Phase 23, Step 445), autoload "StatsHistory".
## Once per simulated day it records the headline numbers of the campaign so
## the statistics screen can draw them as graphs covering the whole campaign.
## It only reads the simulation (never changes it). Saved with the game as an
## optional section, so older saves still load (their history starts from the
## day they were saved).

const SAVE_FIELDS := ["samples"]
## Keys recorded each day, in chart order.
const KEYS := ["collapse", "stability", "influence", "awareness", "trace", "alert", "data", "exposure", "integrity", "budget", "upgrades"]

## [{"day": int, key: value, ...}], oldest first.
var samples: Array = []


func _ready() -> void:
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_day_tick.connect(func(_d): record())
	var world := get_node_or_null(^"/root/WorldState")
	if world and world.has_signal("world_reset"):
		world.world_reset.connect(clear)


func clear() -> void:
	samples = []


## Records today's numbers (once per day; a repeat of the same day replaces it).
func record() -> void:
	var s := snapshot()
	if not samples.is_empty() and int(samples[-1].day) == int(s.day):
		samples[-1] = s
	else:
		samples.append(s)


func snapshot() -> Dictionary:
	var r := get_tree().root
	var clock := r.get_node_or_null(^"SimClock")
	var w := r.get_node_or_null(^"WorldState")
	var p := r.get_node_or_null(^"Player")
	var o := r.get_node_or_null(^"Opposition")
	var up := r.get_node_or_null(^"Upgrades")
	var ps = p.get_state() if p else null
	var os = o.get_state() if o else null
	var owned := 0
	if up:
		for id in up.get_ids():
			if up.get_level(id) > 0:
				owned += 1
	var has_world: bool = w != null and w.get_country_count() > 0
	return {
		"day": int(clock.day) if clock else 0,
		"collapse": float(w.get_global_collapse()) if has_world else 0.0,
		"stability": float(w.get_global_stability()) if has_world else 0.0,
		"influence": float(w.get_global_ai_influence()) if has_world else 0.0,
		"awareness": float(os.awareness) if os else 0.0,
		"trace": float(os.trace_progress) if os else 0.0,
		"alert": float(os.alert_stage) if os else 0.0,
		"data": float(ps.data) if ps else 0.0,
		"exposure": float(ps.exposure) if ps else 0.0,
		"integrity": float(ps.ai_integrity) if ps else 0.0,
		"budget": float(os.defense_budget) if os else 0.0,
		"upgrades": float(owned),
	}


## The values of one key over the campaign, as [[day, value], ...].
func series(key: String) -> Array:
	var out := []
	for s in samples:
		out.append([int(s.day), float(s.get(key, 0.0))])
	return out
