extends Button
## Debug tool: changes one sector's Health in the country selected on the
## world map by a fixed amount (default: Power Health −10).
##
## UI only: the change itself is made by WorldState.change_sector_health()
## with ignore_resilience = true: as a developer debug control it sets exact
## numbers and bypasses gameplay modifiers such as Resilience (−10 removes
## exactly 10). Health stays within 0–100. Disabled while no country is selected or
## when Health can't move any further in that direction.

## The world map whose selection this button acts on (WorldMap node).
@export var map: Control
## Which sector to change (an id from data/world/sectors.json).
@export var sector_id: StringName = &"power"
## Amount to add to Health (negative reduces).
@export var amount: float = -10.0

var _world: Node


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	_world = get_node_or_null(^"/root/WorldState")
	if map == null or _world == null:
		disabled = true
		push_warning("DebugSectorButton: missing map or WorldState")
		return
	var sector_name: String = _world.get_sector_name(sector_id)
	if sector_name == "":
		sector_name = String(sector_id).capitalize()
	text = "%s health %s%s" % [sector_name, "+" if amount >= 0.0 else "−", _num(absf(amount))]
	tooltip_text = "Debug: change the selected country's %s Health by exactly %s (bypasses Resilience)" % [sector_name, _num(amount)]
	pressed.connect(_apply)
	map.region_selected.connect(func(_id): _refresh())
	_world.sector_changed.connect(func(_c, _s, _h): _refresh())
	_world.world_reset.connect(_refresh)
	_refresh()


func _apply() -> void:
	var id: String = map.selected_region_id
	if id != "" and _world.has_country(id):
		_world.change_sector_health(id, sector_id, amount, true)   # debug: exact, bypasses modifiers


func _refresh() -> void:
	var id: String = map.selected_region_id
	var c = _world.get_country(id) if id != "" else null
	var s = c.get_sector(sector_id) if c else null
	if s == null:
		disabled = true
		return
	disabled = (amount < 0.0 and s.health <= 0.0) or (amount > 0.0 and s.health >= 100.0)


## "10" for whole numbers, "2.5" otherwise.
static func _num(v: float) -> String:
	return str(int(v)) if v == roundf(v) else str(v)
