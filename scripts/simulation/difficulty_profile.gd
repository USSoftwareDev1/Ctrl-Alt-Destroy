extends RefCounted
## One difficulty setting (Phase 19, Step 368): editable multipliers that
## change the campaign's tempo and strategic pressure rather than simply
## making governments tougher. Loaded from data/rules/difficulty.json; applied
## by the Difficulty autoload through the modifier system (Step 374).

## Every property, in table order.
const PROPERTIES: Array[StringName] = [&"id", &"name", &"description", &"data_income", &"opposition_budget",
	&"opposition_research_speed", &"ai_upkeep", &"opposition_adaptation", &"event_variability"]

## Display name of each property.
const LABELS := {
	&"id": "ID", &"name": "Name", &"description": "Description",
	&"data_income": "Player Data income", &"opposition_budget": "Opposition budget",
	&"opposition_research_speed": "Opposition research speed", &"ai_upkeep": "AI upkeep",
	&"opposition_adaptation": "Opposition adaptation", &"event_variability": "Crisis event variability",
}

## The statistic each multiplier changes (one "multiply" modifier each).
const MODIFIER_TARGETS := {
	&"data_income": "passive_data",
	&"opposition_budget": "defense_budget_income",
	&"opposition_research_speed": "opposition_research_speed",
	&"ai_upkeep": "upkeep",
	&"opposition_adaptation": "adaptation",
}

var id: String = ""
var name: String = ""
var description: String = ""
var data_income: float = 1.0
var opposition_budget: float = 1.0
var opposition_research_speed: float = 1.0
var ai_upkeep: float = 1.0
var opposition_adaptation: float = 1.0
## A level from data/rules/difficulty.json's event_variability table
## (low / medium / high / extreme), each a multiplier on event probability.
var event_variability: String = "medium"


static func from_dict(d: Dictionary) -> RefCounted:
	var p = load("res://scripts/simulation/difficulty_profile.gd").new()
	p.id = String(d.get("id", "")).strip_edges()
	p.name = String(d.get("name", p.id))
	p.description = String(d.get("description", ""))
	for k in MODIFIER_TARGETS:
		p.set(k, maxf(0.0, float(d.get(String(k), 1.0))))
	p.event_variability = String(d.get("event_variability", "medium")).to_lower()
	return p


func to_dict() -> Dictionary:
	var d := {}
	for k in PROPERTIES:
		d[String(k)] = get(k)
	return d


## Problems with this profile, given the known variability levels.
func get_problems(levels: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if id == "":
		out.append("a difficulty has no id")
	if not levels.has(event_variability):
		out.append("%s: unknown event variability '%s'" % [id, event_variability])
	return out
