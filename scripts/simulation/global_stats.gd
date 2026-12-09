extends RefCounted
## World-wide statistics calculated from all countries' states.
##
## Pure simulation maths, no interface code. Countries are always processed in
## the same fixed order, so results are identical on every run.

const CONFIG_PATH := "res://config/global_stats_config.tres"


## Weighted average of `value_attribute` over `states`, each country weighted
## by its `weight_attribute`:
##     sum(value × weight) / sum(weight)
## If every weight is 0 (or there are no states) the plain average is used
## instead (0 when there are no states). The result stays within 0–100.
static func weighted_average(states: Array, value_attribute: StringName, weight_attribute: StringName) -> float:
	if states.is_empty():
		return 0.0
	var total := 0.0
	var weights := 0.0
	var plain := 0.0
	for s in states:
		# one of the 14 attributes, or another country value (e.g. crisis_pressure)
		var v: float = s.get_value(value_attribute) if s.is_attribute(value_attribute) else float(s.get(value_attribute))
		var w: float = s.get_value(weight_attribute)
		total += v * w
		weights += w
		plain += v
	if weights <= 0.0:
		return plain / states.size()
	return total / weights


## Global stability: countries' stability values averaged, weighted by their
## population weight (both attributes set in config/global_stats_config.tres).
static func global_stability(states: Array, config: Resource = null) -> float:
	if config == null:
		config = load(CONFIG_PATH)
	return weighted_average(states, config.stability_attribute, config.weight_attribute)


## Global crisis pressure (Phase 14): countries' Crisis Pressure averaged,
## weighted by their population weight (0–100): how much crisis stress the
## world as a whole is under. A small country in collapse moves it less than a
## large one.
static func global_crisis_pressure(states: Array, config: Resource = null) -> float:
	if config == null:
		config = load(CONFIG_PATH)
	return weighted_average(states, config.crisis_attribute, config.weight_attribute)


## Global AI influence: countries' AI influence averaged, weighted by their
## population weight (0–100; 100 means every country is fully influenced).
static func global_ai_influence(states: Array, config: Resource = null) -> float:
	if config == null:
		config = load(CONFIG_PATH)
	return weighted_average(states, config.influence_attribute, config.weight_attribute)
