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
@export var selection_color: Color = Color(0.8, 0.45, 1.0)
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
	refresh()


func _draw() -> void:
	if selected:
		draw_rect(Rect2(Vector2(-8, -6), size + Vector2(16, 12)), selection_color, false, selection_width)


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
	bar.value = h
	var t := str(floori(h))
	if value_label.text != t:
		value_label.text = t
	var status_text := ""
	if cid != "":
		var st = _world.get_country(cid).get_sector(sector_id)
		if st:
			status_text = "\nStatus: " + st.get_status_name()
			if st.stress > 0.0:
				status_text += "\nStress: %s / 100" % String.num(st.stress, 1)
	bar.tooltip_text = "%s Health: %s / 100%s" % [name_label.text, String.num(h, 1), status_text]
