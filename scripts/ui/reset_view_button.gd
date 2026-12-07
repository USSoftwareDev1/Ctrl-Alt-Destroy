extends Button
## Resets the world map's zoom and position to the starting whole-world view.
##
## UI only. Greyed out while the map is already at its starting view; enabled
## as soon as the map is zoomed or panned.

## The world map to reset (WorldMap node).
@export var map: Control


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	if map == null:
		disabled = true
		push_warning("ResetViewButton: no map assigned")
		return
	pressed.connect(map.reset_view)
	map.zoom_changed.connect(func(_z): _refresh())
	map.view_moved.connect(_refresh)
	_refresh()


func _refresh() -> void:
	disabled = map.is_default_view()
