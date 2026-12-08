extends Resource
## Editable settings for world-wide statistics.
## The values live in res://config/global_stats_config.tres.

## Attribute averaged to give global stability.
@export var stability_attribute: StringName = &"social_stability"
## Attribute averaged to give global AI influence.
@export var influence_attribute: StringName = &"ai_influence"
## Attribute used as each country's weight in global statistics.
@export var weight_attribute: StringName = &"population_weight"
