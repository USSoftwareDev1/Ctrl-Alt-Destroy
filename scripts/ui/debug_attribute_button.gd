extends Button
## Debug tool: changes one attribute of the selected map country by a fixed
## amount (default: Infrastructure health −10).
##
## UI only: the change itself is made by WorldState.change_attribute(), which
## keeps the value within 0–100. Disabled while no country is selected or when
## the attribute can't move any further in that direction.

## The world map whose selection this button acts on (WorldMap node).
@export var map: Control
## Attribute to change (a CountryState attribute name).
@export var attribute: StringName = &"infrastructure_health"
## Amount to add (negative reduces).
@export var amount: float = -10.0

var _world: Node


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	_world = get_node_or_null(^"/root/WorldState")
	var label: String = load("res://scripts/simulation/country_state.gd").LABELS.get(attribute, String(attribute))
	text = "DEBUG  %s %s%d" % [label, "+" if amount >= 0.0 else "−", absi(roundi(amount))]
	tooltip_text = "Debug: change the selected country's %s by %s" % [label.to_lower(), str(amount)]
	if map == null or _world == null:
		disabled = true
		push_warning("DebugAttributeButton: missing map or WorldState")
		return
	pressed.connect(_apply)
	map.region_selected.connect(func(_id): _refresh())
	_world.country_changed.connect(func(_id, _a, _v): _refresh())
	_world.world_reset.connect(_refresh)
	_refresh()


func _apply() -> void:
	var id: String = map.selected_region_id
	if id != "" and _world.has_country(id):
		_world.change_attribute(id, attribute, amount)


func _refresh() -> void:
	var id: String = map.selected_region_id
	var s = _world.get_country(id) if id != "" else null
	if s == null:
		disabled = true
		return
	var v: float = s.get_value(attribute)
	disabled = (amount < 0.0 and v <= 0.0) or (amount > 0.0 and v >= 100.0)
