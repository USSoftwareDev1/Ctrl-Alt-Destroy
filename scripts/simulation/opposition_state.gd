class_name OppositionState
extends RefCounted
## Simulation state of the opposition: the fictional world coalition that
## fights back against the player's AI (Phase 12).
##
## Pure simulation data, no interface code. One OppositionState lives for the
## whole game in the "Opposition" autoload (scripts/simulation/opposition.gd),
## alongside the player's PlayerState: both sides modify the same simulated
## world.
##
## Statistics (property name — purpose):
##   awareness             how seriously the fictional world perceives the threat
##   trace_progress        progress toward neutralizing the player
##   defense_budget        opposition research currency
##   research_progress     completion of the current technology
##   coalition_unity       effectiveness of international cooperation
##   containment_strength  ability to suppress fictional influence
##   adaptation            resistance to repeatedly used abilities
##   recovery_efficiency   ability to restore affected sectors
##   counter_ai_strength   ability to weaken the stolen AI
##   alert_stage           current level of global emergency
##
## These are the coalition's own, world-wide numbers. They are separate from
## each country's attributes (e.g. a country's "Alert level" and
## "Adaptation") and from sectors' Adaptation to status effects.
##
## Limits: every statistic is a percentage from 0 to 100, except
## defense_budget (a currency: 0 or more, no upper limit) and alert_stage (a
## whole-number stage from 0 to max_alert_stage). Values outside the limits
## are clamped when set; an invalid number becomes 0.
##
## Defense budget is the opposition's own resource (its research currency),
## separate from the player's Data: try_spend_budget() takes it only if there
## is enough (all or nothing, never below 0), earn_budget() adds to it.
##
## Research queue: research_queue is the ordered list of technology ids the
## opposition intends to research (the first is the current one). It is part
## of the state (saved, copied and compared with the statistics); a new state
## starts with an empty queue. The Opposition global manages it.
##
## Starting values: config/opposition_config.tres (provisional balancing
## values); if that file is missing, the defaults in opposition_config.gd.

const CONFIG_PATH := "res://config/opposition_config.tres"
const MIN_VALUE := 0.0
const MAX_PERCENT := 100.0

## Statistic property names, in a fixed order (used for saving, comparing and
## displaying).
const STATS: Array[StringName] = [
	&"awareness", &"trace_progress", &"defense_budget", &"research_progress",
	&"coalition_unity", &"containment_strength", &"adaptation",
	&"recovery_efficiency", &"counter_ai_strength", &"alert_stage",
]

## Statistics measured as a percentage (0–100).
const PERCENT_STATS: Array[StringName] = [
	&"awareness", &"trace_progress", &"research_progress", &"coalition_unity",
	&"containment_strength", &"adaptation", &"recovery_efficiency", &"counter_ai_strength",
]

## Display name of each statistic.
const LABELS := {
	&"awareness": "Awareness",
	&"trace_progress": "Trace progress",
	&"defense_budget": "Defense budget",
	&"research_progress": "Research progress",
	&"coalition_unity": "Coalition unity",
	&"containment_strength": "Containment strength",
	&"adaptation": "Adaptation",
	&"recovery_efficiency": "Recovery efficiency",
	&"counter_ai_strength": "Counter-AI strength",
	&"alert_stage": "Alert stage",
}

## What each statistic means (for tooltips).
const DESCRIPTIONS := {
	&"awareness": "How seriously the fictional world perceives the threat.",
	&"trace_progress": "Progress toward neutralizing the player.",
	&"defense_budget": "Opposition research currency.",
	&"research_progress": "Completion of current technology.",
	&"coalition_unity": "Effectiveness of international cooperation.",
	&"containment_strength": "Ability to suppress fictional influence.",
	&"adaptation": "Resistance to repeatedly used abilities.",
	&"recovery_efficiency": "Ability to restore affected sectors.",
	&"counter_ai_strength": "Ability to weaken the stolen AI.",
	&"alert_stage": "Current level of global emergency.",
}

## Highest alert stage (from the config).
var max_alert_stage: int = 5

## Technology ids waiting to be researched, in order (first = current).
var research_queue: PackedStringArray = PackedStringArray()
## Opposition upgrades it owns (ids from data/opposition/upgrades.json).
var owned_upgrades: PackedStringArray = PackedStringArray()
## Recurring capabilities: hours until each capability may activate again
## ({capability id: hours}; missing = ready), and the ones active now
## ({capability id: {"region": name, "countries": [ids]}}).
var capability_cooldowns: Dictionary = {}
var active_capabilities: Dictionary = {}
## Countdowns started by technologies ({countdown id: {"hours_left": int,
## "completed": bool}}), e.g. Final Intervention's endgame countdown.
var countdowns: Dictionary = {}
## Hours until each opposition ability can be used again ({id: hours};
## missing = ready).
var ability_cooldowns: Dictionary = {}
## The opposition's resource history: its latest Defense Budget changes,
## oldest first, at most 50: [{"time", "change", "reason", "balance"}].
var budget_history: Array = []
## The technology the opposition has paid for and is researching now ("" =
## none). Its completion is research_progress (0–100%).
var active_research: String = ""
## Simulated hours left before the opposition may purchase another technology
## (the minimum research delay; 0 = it may purchase now). Never below 0.
var research_delay_hours: int = 0:
	set(v): research_delay_hours = maxi(0, v)

var awareness: float = 0.0:
	set(v): awareness = _pct(v)
var trace_progress: float = 0.0:
	set(v): trace_progress = _pct(v)
var defense_budget: float = 0.0:
	set(v): defense_budget = 0.0 if is_nan(v) or v < MIN_VALUE else v
var research_progress: float = 0.0:
	set(v): research_progress = _pct(v)
var coalition_unity: float = 0.0:
	set(v): coalition_unity = _pct(v)
var containment_strength: float = 0.0:
	set(v): containment_strength = _pct(v)
var adaptation: float = 0.0:
	set(v): adaptation = _pct(v)
var recovery_efficiency: float = 0.0:
	set(v): recovery_efficiency = _pct(v)
var counter_ai_strength: float = 0.0:
	set(v): counter_ai_strength = _pct(v)
## A whole number, 0 to max_alert_stage.
var alert_stage: int = 0:
	set(v): alert_stage = clampi(v, 0, max_alert_stage)


func _init() -> void:
	apply_config(load_config())


## The editable starting values (config/opposition_config.tres), or the
## defaults built into opposition_config.gd if the file is missing.
static func load_config() -> Resource:
	if ResourceLoader.exists(CONFIG_PATH):
		return load(CONFIG_PATH)
	push_error("OppositionState: cannot open %s; using built-in starting values" % CONFIG_PATH)
	return load("res://scripts/simulation/opposition_config.gd").new()


## Sets every statistic to the starting values in an OppositionConfig resource.
func apply_config(config: Resource) -> void:
	max_alert_stage = maxi(1, config.max_alert_stage)
	for s in STATS:
		set(s, config.get("start_" + String(s)))


## Reads a statistic by name (0 and an error for unknown names).
func get_value(stat: StringName) -> float:
	if not is_stat(stat):
		push_error("OppositionState: unknown statistic '%s'" % stat)
		return 0.0
	return float(get(stat))


## Sets a statistic by name, clamped to its limits (alert_stage is rounded to
## a whole stage). Unknown names report an error.
func set_value(stat: StringName, value: float) -> void:
	if not is_stat(stat):
		push_error("OppositionState: unknown statistic '%s'" % stat)
		return
	if stat == &"alert_stage":
		alert_stage = roundi(value) if not is_nan(value) else 0
	else:
		set(stat, value)


## Adds `amount` to a statistic (clamped) and returns the new value.
func change_value(stat: StringName, amount: float) -> float:
	set_value(stat, get_value(stat) + amount)
	return get_value(stat)


## Spends `amount` of the defense budget if there is enough: subtracts it and
## returns true. Otherwise changes nothing and returns false (the budget can
## never go below 0). Spending exactly everything succeeds; 0 succeeds and
## changes nothing. A negative or invalid amount is refused.
func try_spend_budget(amount: float) -> bool:
	if is_nan(amount) or is_inf(amount) or amount < 0.0 or amount > defense_budget:
		return false
	defense_budget -= amount
	return true


## Adds `amount` to the defense budget and returns true. A negative or
## invalid amount is refused (returns false, changes nothing), so this can't
## be used to take budget away.
func earn_budget(amount: float) -> bool:
	if is_nan(amount) or is_inf(amount) or amount < 0.0:
		return false
	defense_budget += amount
	return true


## All statistics as a Dictionary (JSON-ready; from_dict(to_dict()) gives an
## equal copy).
func to_dict() -> Dictionary:
	var d := {}
	for s in STATS:
		d[String(s)] = get(s)
	d["research_queue"] = Array(research_queue)
	d["owned_upgrades"] = Array(owned_upgrades)
	d["research_delay_hours"] = research_delay_hours
	d["active_research"] = active_research
	d["capability_cooldowns"] = capability_cooldowns.duplicate(true)
	d["active_capabilities"] = active_capabilities.duplicate(true)
	d["countdowns"] = countdowns.duplicate(true)
	d["ability_cooldowns"] = ability_cooldowns.duplicate(true)
	d["budget_history"] = budget_history.duplicate(true)
	return d


## Builds a state from a Dictionary made by to_dict(). Missing values keep
## their starting values; unknown keys are ignored; values are clamped.
static func from_dict(d: Dictionary) -> RefCounted:
	var o = load("res://scripts/simulation/opposition_state.gd").new()
	for s in STATS:
		if d.has(String(s)):
			o.set_value(s, float(d[String(s)]))
	if typeof(d.get("research_queue")) in [TYPE_ARRAY, TYPE_PACKED_STRING_ARRAY]:
		o.research_queue = PackedStringArray(Array(d.research_queue).map(func(x): return String(x)))
	if typeof(d.get("owned_upgrades")) in [TYPE_ARRAY, TYPE_PACKED_STRING_ARRAY]:
		o.owned_upgrades = PackedStringArray(Array(d.owned_upgrades).map(func(x): return String(x)))
	if d.has("research_delay_hours"):
		o.research_delay_hours = int(d.research_delay_hours)
	if d.has("active_research"):
		o.active_research = String(d.active_research)
	if typeof(d.get("capability_cooldowns")) == TYPE_DICTIONARY:
		for k in d.capability_cooldowns:
			o.capability_cooldowns[String(k)] = int(d.capability_cooldowns[k])
	if typeof(d.get("active_capabilities")) == TYPE_DICTIONARY:
		o.active_capabilities = d.active_capabilities.duplicate(true)
	if typeof(d.get("countdowns")) == TYPE_DICTIONARY:
		for k in d.countdowns:
			var c = d.countdowns[k]
			o.countdowns[String(k)] = {"hours_left": int(c.get("hours_left", 0)), "completed": bool(c.get("completed", false))}
	if typeof(d.get("ability_cooldowns")) == TYPE_DICTIONARY:
		for k in d.ability_cooldowns:
			o.ability_cooldowns[String(k)] = int(d.ability_cooldowns[k])
	if typeof(d.get("budget_history")) == TYPE_ARRAY:
		o.budget_history = d.budget_history.duplicate(true)
	return o


## An independent copy of this state.
func copy() -> RefCounted:
	return from_dict(to_dict())


## True if every statistic is exactly equal to `other`'s.
func equals(other: RefCounted) -> bool:
	if other == null:
		return false
	for s in STATS:
		if get(s) != other.get(s):
			return false
	return research_queue == other.research_queue and owned_upgrades == other.owned_upgrades and research_delay_hours == other.research_delay_hours and active_research == other.active_research and capability_cooldowns == other.capability_cooldowns and active_capabilities == other.active_capabilities and countdowns == other.countdowns and ability_cooldowns == other.ability_cooldowns and budget_history == other.budget_history


## True if `stat` is one of the opposition's statistics.
static func is_stat(stat: StringName) -> bool:
	return STATS.has(stat)


## True if `stat` is measured as a percentage (0–100).
static func is_percent(stat: StringName) -> bool:
	return PERCENT_STATS.has(stat)


static func _pct(v: float) -> float:
	return 0.0 if is_nan(v) else clampf(v, MIN_VALUE, MAX_PERCENT)
