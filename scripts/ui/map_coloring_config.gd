extends Resource
## Editable settings for colouring map countries by their attributes.
## The values live in res://config/map_coloring_config.tres.
##
## Each overlay (see map_overlay.gd) names an attribute and a colour scale; the
## overlay selector on the World screen switches between them.

## Colour countries by the selected overlay (off = plain land colour from the theme).
@export var enabled: bool = true
## The overlays the player can choose from, in button order.
@export var overlays: Array[Resource] = []
## Overlay shown when the game starts (index into overlays).
@export var default_overlay: int = 0

@export_group("Sector overlays")
## One extra overlay per sector in data/world/sectors.json, colouring each
## country by that sector's Health (chosen from the selector's sector list).
@export var sector_overlays: bool = true
## Colour scale for every sector overlay, from Health 0 (left) to 100 (right).
@export var sector_gradient: Gradient
## Hover text for a sector overlay; %s is the sector's name.
@export var sector_description: String = "%s health in every country."
