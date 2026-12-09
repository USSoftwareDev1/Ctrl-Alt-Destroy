extends RefCounted
## The opposition's AI decision engine (Phase 12): scores the fictional
## research available to the opposition according to current game conditions.
##
## Scoring rules come from data/opposition/decision_rules.json. Every game
## condition is a number from 0 to 1 read fresh from the simulation (see
## read_conditions()); a technology's score is
##   score = base + Σ (weight × condition)
## with base and weights from its "ai_priority" in
## data/opposition/upgrades.json, falling back to the rules' default_base and
## default_weights. Higher score = more attractive.
##
## Scoring only: it decides nothing and changes nothing. Pure simulation code,
## no interface.

const RULES_PATH := "res://data/opposition/decision_rules.json"

## Condition name -> description (from the rules file). Only these names can
## be weighted.
var conditions := {}
var default_base: float = 0.0
var default_weights := {}
## An ability is used only if its score reaches this (decision_rules.json).
var ability_threshold: float = 20.0
## Most ability activations per simulated hour.
var abilities_per_hour: int = 1
var problems := PackedStringArray()


static func load_rules(path: String = RULES_PATH) -> RefCounted:
	var e = load("res://scripts/simulation/opposition_decision_engine.gd").new()
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("conditions")) != TYPE_DICTIONARY:
		e.problems.append("cannot read \"conditions\" from %s" % path)
		return e
	for c in parsed.conditions:
		if not READERS.has(String(c)):
			e.problems.append("decision rules: unknown condition '%s'" % c)
			continue
		e.conditions[String(c)] = String(parsed.conditions[c])
	e.default_base = float(parsed.get("default_base", 0.0))
	e.default_weights = e.clean_weights(parsed.get("default_weights", {}), "default_weights")
	e.ability_threshold = float(parsed.get("ability_threshold", 20.0))
	e.abilities_per_hour = maxi(0, int(parsed.get("abilities_per_hour", 1)))
	return e


## Every condition the engine knows how to read.
const READERS := ["player_exposure", "global_ai_influence", "awareness", "trace_progress", "alert_stage", "affordability"]


## Keeps only weights on known conditions (others are reported).
func clean_weights(w, where: String) -> Dictionary:
	var out := {}
	if typeof(w) != TYPE_DICTIONARY:
		return out
	for c in w:
		if not conditions.has(String(c)):
			problems.append("%s: unknown condition '%s'" % [where, c])
			continue
		out[String(c)] = float(w[c])
	return out


## The game conditions now (each 0–1) for a technology costing `cost`.
func read_conditions(tree: SceneTree, cost: float) -> Dictionary:
	var root := tree.root
	var opp := root.get_node_or_null(^"Opposition")
	var player := root.get_node_or_null(^"Player")
	var world := root.get_node_or_null(^"WorldState")
	var st = opp.get_state() if opp else null
	var ps = player.get_state() if player else null
	var out := {}
	for c in conditions:
		var v := 0.0
		match c:
			"player_exposure": v = ps.get_value(&"exposure") / 100.0 if ps else 0.0
			"global_ai_influence": v = world.get_global_ai_influence() / 100.0 if world else 0.0
			"awareness": v = st.awareness / 100.0 if st else 0.0
			"trace_progress": v = st.trace_progress / 100.0 if st else 0.0
			"alert_stage": v = float(st.alert_stage) / maxf(1.0, st.max_alert_stage) if st else 0.0
			"affordability": v = 1.0 if cost <= 0.0 else (minf(1.0, st.defense_budget / cost) if st else 0.0)
		out[c] = clampf(v, 0.0, 1.0)
	return out


## Scores one technology. `priority` is its "ai_priority" ({base, weights}).
## Returns {score, base, parts: [{condition, value, weight, points}]}.
func score(priority: Dictionary, conds: Dictionary) -> Dictionary:
	var base: float = float(priority.get("base", default_base))
	var weights := default_weights.duplicate()
	weights.merge(priority.get("weights", {}), true)
	var total := base
	var parts := []
	for c in conditions:
		var w: float = weights.get(c, 0.0)
		if w == 0.0:
			continue
		var pts: float = w * conds.get(c, 0.0)
		total += pts
		parts.append({"condition": c, "value": conds.get(c, 0.0), "weight": w, "points": pts})
	return {"score": total, "base": base, "parts": parts}
