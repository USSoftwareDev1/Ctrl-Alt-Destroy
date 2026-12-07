extends Resource
## Editable settings for generating fictional starting attributes.
## The values live in res://config/country_generation_config.tres.
##
## Nothing here is based on real-world data: each country's starting numbers
## are drawn at random, from the ranges below, using a fixed seed.

## World seed. The same seed always produces exactly the same starting world;
## change it to get a different (but equally repeatable) world.
@export var world_seed: int = 20261207

## Starting range for each attribute, as Vector2(min, max) on the 0–100 scale.
## Any attribute left out uses default_range.
@export var ranges: Dictionary = {}

## Range used for attributes not listed in `ranges`.
@export var default_range := Vector2(20.0, 80.0)

## Starting values are rounded to this step (0.1 = one decimal place).
@export_range(0.0, 10.0, 0.01) var round_to: float = 0.1

@export_group("Fairness")
## When on, every country's "resistance" attributes are balanced to the same
## total, so no country starts objectively easier to influence than another.
## Each country still has its own random mix of strengths and weaknesses.
@export var balance_resistance: bool = true
## Attributes where a higher value makes a country harder to influence.
@export var resistance_attributes: PackedStringArray = PackedStringArray([
	"security", "infrastructure_health", "economic_health", "social_stability",
	"government_capacity", "research_capacity", "international_cooperation",
	"recovery_capacity", "adaptation", "offline_resilience"])
## Attributes where a higher value makes a country easier to influence; they
## count in reverse towards the balanced total.
@export var vulnerability_attributes: PackedStringArray = PackedStringArray(["digitalization"])
