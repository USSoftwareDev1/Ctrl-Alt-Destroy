extends HBoxContainer
## Row of buttons that switches the world map's colour overlay
## (Stability, Security, AI influence, Alert level by default).
##
## UI only. One toggle button per overlay in the map's colouring config; the
## button for the current overlay stays lit. Hovering a button explains its
## colour scale.

## The world map to control (WorldMap node).
@export var map: Control
## Extra space on each side of a button's label, in pixels.
@export var label_padding: float = 10.0

var _group := ButtonGroup.new()


func _ready() -> void:
	if map == null:
		push_warning("MapOverlaySelector: no map assigned")
		return
	for i in map.get_overlay_count():
		var o: Resource = map.coloring.overlays[i]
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
		var font: Font = b.get_theme_font(&"font")
		var text_w: float = font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size(&"font_size")).x
		b.custom_minimum_size.x = ceilf(text_w + label_padding * 2.0)
	map.overlay_changed.connect(_light)
	_light(map.current_overlay)


func _light(index: int) -> void:
	for i in get_child_count():
		(get_child(i) as Button).set_pressed_no_signal(i == index)
