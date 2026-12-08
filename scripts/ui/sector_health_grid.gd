extends GridContainer
## The Systems screen's sector health bars: one bar (sector_health_bar.gd) per
## sector in data/world/sectors.json, in file order, laid out in `columns`
## columns. Built from the sector list when the screen loads, so adding a
## sector to the data file adds its bar automatically.
##
## Display only: each bar reads WorldState and never changes it. Bars are
## named "<SectorName>Health" (e.g. "PowerHealth", "WaterHealth").
##
## Clicking a bar selects its sector (outlined); clicking it again clears the
## selection. Ctrl-click (or Shift-click) adds a sector to the selection or
## removes it, for abilities that target several sectors. The selected sector is the target of sector abilities, together
## with the country selected on the world map.

## Emitted when the selection changes (the current sector; &"" = none).
signal sector_selected(sector_id: StringName)

## The current sector: the one selected, or the last one added (&"" = none).
var selected_sector_id: StringName = &""
## Every selected sector, in the order chosen ([] = none).
var selected_sector_ids: Array = []

const SECTOR_HEALTH_BAR := preload("res://scripts/ui/sector_health_bar.gd")

## The world map whose selected country the bars show (WorldMap node).
@export var map: Control
## Space between bars.
@export var h_gap: int = 32
@export var v_gap: int = 24


func _ready() -> void:
	add_theme_constant_override(&"h_separation", h_gap)
	add_theme_constant_override(&"v_separation", v_gap)
	var world := get_node_or_null(^"/root/WorldState")
	if world == null:
		push_warning("SectorHealthGrid: WorldState not found")
		return
	for sector in world.get_sector_list():
		var bar = SECTOR_HEALTH_BAR.new()
		bar.name = "%sHealth" % String(sector.name).replace(" ", "")
		bar.map = map
		bar.sector_id = sector.id
		bar.mouse_filter = Control.MOUSE_FILTER_PASS
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		bar.tooltip_text = "Click to select %s (Ctrl-click to add it to, or remove it from, a multi-sector target)" % sector.name
		bar.gui_input.connect(_on_bar_input.bind(sector.id))
		add_child(bar)


## Selects a single sector (&"" or an unknown id clears the selection).
func select_sector(sector_id: StringName) -> void:
	select_sectors([sector_id] if sector_id != &"" else [])


## Selects exactly these sectors (unknown ids and repeats are dropped; the
## last one is the "current" sector, selected_sector_id).
func select_sectors(ids: Array) -> void:
	var clean := []
	for i in ids:
		var sid := StringName(String(i))
		if get_bar(sid) != null and not clean.has(sid):
			clean.append(sid)
	if clean == selected_sector_ids:
		return
	selected_sector_ids = clean
	selected_sector_id = clean.back() if not clean.is_empty() else &""
	for b in get_children():
		b.selected = clean.has(b.sector_id)
	sector_selected.emit(selected_sector_id)


## Adds a sector to the selection, or removes it if already selected
## (Ctrl/Shift-click).
func toggle_sector(sector_id: StringName) -> void:
	var ids := selected_sector_ids.duplicate()
	if ids.has(sector_id):
		ids.erase(sector_id)
	else:
		ids.append(sector_id)
	select_sectors(ids)


func _on_bar_input(event: InputEvent, sector_id: StringName) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if event.ctrl_pressed or event.shift_pressed or event.meta_pressed:
			toggle_sector(sector_id)
		elif selected_sector_ids == [sector_id]:
			select_sector(&"")
		else:
			select_sector(sector_id)
		accept_event()

## The bar of one sector (null if none).
func get_bar(sector_id: StringName) -> Control:
	for c in get_children():
		if c.sector_id == sector_id:
			return c
	return null
