extends HBoxContainer
## Row of controls that switches the world map's colour overlay.
##
## UI only. One toggle button per attribute overlay in the map's colouring
## config (Stability, Security, AI influence, Alert level by default); the
## button for the current overlay stays lit. After them, a "Sector health"
## drop-down lists one overlay per sector (Power … Government, built from
## data/world/sectors.json), colouring every country by that sector's Health
## to show its global condition. Hovering explains the colour scale.

## The world map to control (WorldMap node).
@export var map: Control
## Extra space on each side of a button's label, in pixels.
@export var label_padding: float = 10.0
## Text the sector drop-down shows while an attribute overlay is selected.
@export var sector_prompt: String = "Sector health"

var _group := ButtonGroup.new()
var _buttons := {}          # overlay index -> Button
## The sector overlay drop-down (null if there are no sector overlays).
var sector_menu: OptionButton


func _ready() -> void:
	if map == null:
		push_warning("MapOverlaySelector: no map assigned")
		return
	var sector_indexes := []
	for i in map.get_overlay_count():
		var o: Resource = map.get_overlay_at(i)
		if o.sector != &"":
			sector_indexes.append(i)
			continue
		var b := Button.new()
		b.name = String(o.attribute)
		b.text = o.display_name
		b.tooltip_text = o.description
		b.toggle_mode = true
		b.button_group = _group
		b.focus_mode = Control.FOCUS_NONE
		b.theme_type_variation = &"HeaderButton"
		b.custom_minimum_size = Vector2(0, 28)
		b.pressed.connect(map.set_overlay.bind(i))
		add_child(b)
		_fit(b, b.text)
		_buttons[i] = b
	if not sector_indexes.is_empty():
		sector_menu = OptionButton.new()
		sector_menu.name = "SectorOverlay"
		sector_menu.focus_mode = Control.FOCUS_NONE
		sector_menu.theme_type_variation = &"HeaderButton"
		sector_menu.custom_minimum_size = Vector2(0, 28)
		sector_menu.add_item(sector_prompt, -1)
		sector_menu.set_item_disabled(0, true)
		var longest := sector_prompt
		for i in sector_indexes:
			var o: Resource = map.get_overlay_at(i)
			sector_menu.add_item(o.display_name, i)
			sector_menu.set_item_tooltip(sector_menu.item_count - 1, o.description)
			if o.display_name.length() > longest.length():
				longest = o.display_name
		sector_menu.tooltip_text = "Colour every country by one sector's Health"
		sector_menu.item_selected.connect(_on_sector_chosen)
		add_child(sector_menu)
		_fit(sector_menu, longest + "    ")   # room for the arrow
	map.overlay_changed.connect(_light)
	_light(map.current_overlay)


## Chooses the overlay for one sector, as if picked from the drop-down.
func choose_sector(sector_id: StringName) -> void:
	var i: int = map.get_sector_overlay_index(sector_id)
	if i >= 0:
		map.set_overlay(i)


func _on_sector_chosen(item: int) -> void:
	var overlay: int = sector_menu.get_item_id(item)
	if overlay >= 0:
		map.set_overlay(overlay)


func _light(index: int) -> void:
	for i in _buttons:
		_buttons[i].set_pressed_no_signal(i == index)
	if sector_menu:
		var item := sector_menu.get_item_index(index) if index >= 0 else -1
		var o: Resource = map.get_overlay_at(index)
		sector_menu.select(item if o and o.sector != &"" and item >= 0 else 0)


func _fit(b: Button, text: String) -> void:
	var font: Font = b.get_theme_font(&"font")
	var text_w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size(&"font_size")).x
	b.custom_minimum_size.x = ceilf(text_w + label_padding * 2.0)
