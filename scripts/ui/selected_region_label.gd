extends Label
## Shows the name of the region selected on the world map, in the information panel.
##
## Display only: listens to the map's region_selected signal. When nothing is
## selected it shows empty_text in a dimmer style.

## The world map to follow (WorldMap node).
@export var map: Control
## Text shown when no region is selected.
@export var empty_text: String = "No country selected"
## Theme style used for a selected region's name.
@export var name_variation: StringName = &"InfoTitle"
## Theme style used for empty_text.
@export var empty_variation: StringName = &"InfoEmpty"


func _ready() -> void:
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if map == null:
		push_warning("SelectedRegionLabel: no map assigned")
		_show("")
		return
	map.region_selected.connect(_show)
	_show(map.selected_region_id)


func _show(region_id: String) -> void:
	var data = map.get_data() if map else null
	if region_id == "" or data == null or not data.has_region(region_id):
		text = empty_text
		theme_type_variation = empty_variation
	else:
		text = data.get_region(region_id).name
		theme_type_variation = name_variation
