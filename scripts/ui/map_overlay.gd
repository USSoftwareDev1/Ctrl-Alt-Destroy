extends Resource
## One map overlay: which country attribute (or which sector's Health)
## colours the map, and how.

## Name shown on the selector button.
@export var display_name: String = ""
## CountryState value the colour follows: one of its attributes, or another
## 0–100 country value such as crisis_pressure (Crisis Pressure).
@export var attribute: StringName = &"social_stability"
## If set, the colour follows this sector's Health in each country instead of
## `attribute` (an id from data/world/sectors.json). Sector overlays are made
## by the map from the sector list (see map_coloring_config.gd).
@export var sector: StringName = &""
## Colour scale from 0 (left) to 100 (right).
@export var gradient: Gradient
## Explanation shown when hovering the selector button.
@export_multiline var description: String = ""
