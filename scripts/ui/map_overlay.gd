extends Resource
## One map overlay: which country attribute colours the map, and how.

## Name shown on the selector button.
@export var display_name: String = ""
## CountryState attribute the colour follows.
@export var attribute: StringName = &"social_stability"
## Colour scale from 0 (left) to 100 (right).
@export var gradient: Gradient
## Explanation shown when hovering the selector button.
@export_multiline var description: String = ""
