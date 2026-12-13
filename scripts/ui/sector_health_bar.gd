extends VBoxContainer
## One sector's Health as a bar on the Systems screen, e.g. "Power  100".
##
## Display only: reads WorldState and never changes it. Shows the country
## selected on the world map; with no country selected it shows the world
## average (population-weighted, WorldState.get_sector_average). Re-reads the
## value every frame, so any change shows at once, even while paused.

## The world map whose selected country is shown (WorldMap node).
@export var map: Control
## Which sector to show (an id from data/world/sectors.json).
@export var sector_id: StringName = &"power"
## Shown above the bar when no country is selected.
@export var world_text: String = "World average"
## Outline drawn around the bar while its sector is the selected one.
@export var selection_color: Color = Color(0.24, 0.86, 0.95)
@export var selection_width: float = 2.0

## True while this bar's sector is selected (set by SectorHealthGrid).
var selected := false:
	set(v):
		if selected != v:
			selected = v
			queue_redraw()

var name_label: Label
var target_label: Label
var bar: ProgressBar
var value_label: Label

var _world: Node


func _ready() -> void:
	_world = get_node_or_null(^"/root/WorldState")
	add_theme_constant_override(&"separation", 6)
	name_label = Label.new()
	name_label.name = "SectorName"
	name_label.theme_type_variation = &"InfoTitle"
	target_label = Label.new()
	target_label.name = "Target"
	target_label.theme_type_variation = &"AttributeName"
	var row := HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override(&"separation", 12)
	bar = ProgressBar.new()
	bar.name = "Bar"
	bar.theme_type_variation = &"AttributeBar"
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.step = 0.01   # ProgressBar rounds to whole numbers by default
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 18)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	value_label = Label.new()
	value_label.name = "Value"
	value_label.theme_type_variation = &"AttributeValue"
	value_label.custom_minimum_size.x = 40
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(bar)
	row.add_child(value_label)
	# Clicks anywhere on the bar reach this container (for selecting the sector).
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	bar.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(name_label)
	add_child(target_label)
	add_child(row)
	_style()
	refresh()


# ---- Phase 23 look: a status tile --------------------------------------------

const STATUS_COLORS := {&"operational": Color(0.16, 0.76, 0.66), &"strained": Color(1.0, 0.71, 0.28),
	&"critical": Color(1.0, 0.33, 0.37), &"collapsed": Color(0.62, 0.12, 0.18), &"disabled": Color(0.3, 0.38, 0.43)}
var status_chip: Label
var _status: StringName = &""
var _status_color := Color(0.16, 0.76, 0.66)
var _hover := false


func _style() -> void:
	name_label.theme_type_variation = &""
	name_label.add_theme_font_override(&"font", UiTokens.font("display"))
	name_label.add_theme_font_size_override(&"font_size", UiTokens.fs(15))
	name_label.add_theme_color_override(&"font_color", UiTokens.TEXT_BRIGHT)
	target_label.theme_type_variation = &""
	target_label.add_theme_font_override(&"font", UiTokens.font("tech"))
	target_label.add_theme_font_size_override(&"font_size", UiTokens.fs(12))
	target_label.add_theme_color_override(&"font_color", UiTokens.TEXT_DIM)
	value_label.theme_type_variation = &""
	value_label.add_theme_font_override(&"font", UiTokens.font("mono_bold"))
	value_label.add_theme_font_size_override(&"font_size", UiTokens.fs(18))
	value_label.add_theme_color_override(&"font_color", UiTokens.TEXT_BRIGHT)
	value_label.custom_minimum_size.x = 44
	bar.custom_minimum_size = Vector2(0, 10)
	var bg := preload("res://scripts/ui/design/ui_surfaces.gd").plate(UiTokens.BG_DEEP, UiTokens.LINE, {"cut": 2, "slice": 4, "state": "sunken", "shadow": 0.0, "margin": 0})
	bar.add_theme_stylebox_override(&"background", bg)
	bar.draw.connect(_draw_ticks)
	status_chip = UiTokens.label("", 11, UiTokens.TEAL, "tech")
	status_chip.name = "StatusChip"
	status_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_chip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	status_chip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	name_label.add_child(status_chip)
	# visual-first: the status shows as a glowing lamp (hover for its name);
	# the chip label stays as the source of the text and colour
	status_chip.visible = false
	# third pass: the screen header names the target, so the tile stays compact
	target_label.visible = false
	if selection_color.is_equal_approx(Color(0.24, 0.86, 0.95)):
		selection_color = UiTokens.CYAN
	bar.custom_minimum_size = Vector2(0, 12)
	mouse_entered.connect(func(): _hover = true; queue_redraw())
	mouse_exited.connect(func(): _hover = false; queue_redraw())


# The status thresholds the world's sectors use (shared, read-only).
func _thresholds() -> Array:
	var ids: PackedStringArray = _world.get_country_ids()
	if ids.is_empty():
		return []
	var sct = _world.get_country(ids[0]).get_sector(sector_id)
	return sct.status_thresholds if sct else []


# Ten segments: thin dark notches over the bar.
func _draw_ticks() -> void:
	var w := bar.size.x
	for i in range(1, 10):
		var x := roundf(w * i / 10.0)
		bar.draw_line(Vector2(x, 1), Vector2(x, bar.size.y - 1), Color(0.01, 0.02, 0.03, 0.9), 2.0)


func _set_status(id: StringName, status_name: String) -> void:
	if id == _status:
		return
	_status = id
	_status_color = STATUS_COLORS.get(id, UiTokens.CYAN)
	status_chip.text = status_name.to_upper()
	status_chip.add_theme_color_override(&"font_color", _status_color)
	var fill := preload("res://scripts/ui/design/ui_surfaces.gd").plate(_status_color.darkened(0.05), _status_color.lightened(0.35), {"cut": 2, "slice": 4, "shadow": 0.0, "margin": 0})
	bar.add_theme_stylebox_override(&"fill", fill)
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2(-14, -12), size + Vector2(28, 24))
	var surf := preload("res://scripts/ui/design/ui_surfaces.gd")
	var face := UiTokens.PANEL_RAISED.lerp(selection_color, 0.07 if selected else (0.03 if _hover else 0.0))
	face.a = 1.0
	var edge := selection_color if selected else (UiTokens.LINE_BRIGHT if _hover else UiTokens.LINE)
	var opts := {"cut": UiTokens.CUT, "diag": true, "shadow": 0.55, "margin": 0}
	if selected:
		opts["glow"] = Color(selection_color.r, selection_color.g, selection_color.b, 0.16)
		opts["brackets"] = selection_color.lightened(0.3)
	draw_style_box(surf.plate(face, edge, opts), r)
	# status light: a lit strip along the left edge with a soft halo
	var strip := Rect2(r.position + Vector2(5, 10), Vector2(3, r.size.y - 20))
	draw_rect(strip.grow(2), Color(_status_color.r, _status_color.g, _status_color.b, 0.18))
	draw_rect(strip, _status_color)
	# status lamp, top right
	var lamp := Vector2(size.x - 6.0, name_label.position.y + name_label.size.y * 0.5)
	for k in 3:
		draw_circle(lamp, 13.0 - k * 3.0, Color(_status_color.r, _status_color.g, _status_color.b, 0.07 + k * 0.06))
	draw_circle(lamp, 6.5, Color(0, 0, 0, 0.6))
	draw_circle(lamp, 5.5, _status_color.darkened(0.15))
	draw_circle(lamp, 3.8, _status_color.lightened(0.3))
	draw_circle(lamp + Vector2(-1.5, -1.7), 1.5, Color(1, 1, 1, 0.75))


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		refresh()


## Id of the country shown ("" = world average).
func get_country_id() -> String:
	if map == null or _world == null:
		return ""
	var id: String = map.selected_region_id
	return id if _world.has_country(id) else ""


## Re-reads the shown Health.
func refresh() -> void:
	if _world == null:
		return
	var sector_name: String = _world.get_sector_name(sector_id)
	name_label.text = sector_name if sector_name != "" else String(sector_id).capitalize()
	var cid := get_country_id()
	var h := 0.0
	if cid == "":
		target_label.text = world_text
		h = _world.get_sector_average(sector_id)
	else:
		var data = map.get_data() if map.has_method("get_data") else null
		target_label.text = data.get_region(cid).name if data and data.has_region(cid) else cid
		var s = _world.get_country(cid).get_sector(sector_id)
		h = s.health if s else 0.0
	_fit_name()
	bar.value = h
	var t := str(floori(h))
	if value_label.text != t:
		value_label.text = t
	if cid == "":   # the world average gets the status its Health would have
		for th in _thresholds():
			if h >= th.min_health:
				_set_status(th.status, th.name)
				break
	else:
		var sct = _world.get_country(cid).get_sector(sector_id)
		if sct:
			_set_status(sct.status, sct.get_status_name())
	var status_text := ""
	if cid != "":
		var st = _world.get_country(cid).get_sector(sector_id)
		if st:
			status_text = "\nStatus: " + st.get_status_name()
			if st.stress > 0.0:
				status_text += "\nStress: %s / 100" % String.num(st.stress, 1)
	bar.tooltip_text = "%s Health: %s / 100%s" % [name_label.text, String.num(h, 1), status_text]
	tooltip_text = "%s  ·  %s  ·  %d / 100" % [name_label.text, status_chip.text.capitalize(), floori(h)]


# Long names ("Communications", "Transportation") shrink a little so they
# never run into the status chip.
var _fitted_for := ""
func _fit_name() -> void:
	var key := "%s|%s|%d" % [name_label.text, status_chip.text, int(size.x)]
	if key == _fitted_for or size.x <= 0.0:
		return
	_fitted_for = key
	var font := name_label.get_theme_font(&"font")
	var room := size.x - 28.0
	var fsz := UiTokens.fs(15)
	while fsz > 11 and font.get_string_size(name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x > room:
		fsz -= 1
	name_label.add_theme_font_size_override(&"font_size", fsz)
