extends Button
## Debug tool: gives or removes one gameplay status (default Volatile) on the
## country selected on the world map, through WorldState.set_country_status.
## Shows "Make Volatile (48 h)" or "Remove Volatile (31 h left)"; giving it
## uses the status's duration_hours. Disabled while no country is
## selected or the status isn't available in data/rules/status_interactions.json.

## The world map whose selection this button acts on (WorldMap node).
@export var map: Control
## Which status to toggle (an id from data/rules/status_interactions.json).
@export var status_id: String = "volatile"

var _world: Node
var _si: Node


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	_world = get_node_or_null(^"/root/WorldState")
	_si = get_node_or_null(^"/root/StatusInteractions")
	if map == null or _world == null or _si == null:
		disabled = true
		push_warning("DebugStatusButton: missing map, WorldState or StatusInteractions")
		return
	tooltip_text = "Debug: give or remove the %s status on the selected country" % _si.get_status_name(status_id)
	pressed.connect(_apply)
	map.region_selected.connect(func(_id): _refresh())
	_world.country_status_changed.connect(func(_c, _s, _a): _refresh())
	_world.world_reset.connect(_refresh)
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): _refresh())   # hours left / expiry
	_refresh()


func _apply() -> void:
	var id: String = map.selected_region_id
	if id != "" and _world.has_country(id):
		_world.set_country_status(id, status_id, not _world.has_country_status(id, status_id))


func _refresh() -> void:
	var id: String = map.selected_region_id
	var on: bool = id != "" and _world.has_country_status(id, status_id)
	var nm: String = _si.get_status_name(status_id)
	text = "Remove %s (%d h left)" % [nm, _world.get_status_hours_left(id, status_id)] if on else "Make %s (%d h)" % [nm, _si.get_status_duration(status_id)]
	var base := "Debug: give or remove the %s status on the selected country (lasts %d h, up to %d stack%s)" % [nm, _si.get_status_duration(status_id), _si.get_max_stacks(status_id), "" if _si.get_max_stacks(status_id) == 1 else "s"]
	if on:
		base += "\nNow: stacks %d of %d, %s left" % [_world.get_status_stacks(id, status_id), _si.get_max_stacks(status_id), _world.describe_status_hours(id, status_id)]
	tooltip_text = base
	disabled = id == "" or not _world.has_country(id) or (not on and not _si.is_available(status_id))
