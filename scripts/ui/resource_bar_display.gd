extends HBoxContainer
## Shows the player's five resources in the resource bar:
## Data, Compute, Energy, AI Integrity and Exposure.
##
## Display only: reads the Player global's PlayerState and never changes it.
## Each resource is a name followed by its value; percentage resources get a
## "%". Values are shown rounded down, so the bar never shows more than you
## have. Resources listed in warning_resources (Exposure) use the red warning
## style, and the rest use green. Hovering a resource explains it.
##
## The bar re-reads the values every frame, so any change, from any system
## and even while paused, shows on the next frame. Reading doesn't advance the
## simulation, so frame rate never affects gameplay.

## Resources drawn in the red warning style (ones you want to keep low).
@export var warning_resources: Array[StringName] = [&"exposure"]
## Space between a resource's name and its value, in pixels.
@export var name_value_gap: int = 8
## Tooltip for each resource.
@export var descriptions := {
	&"data": "Data: spendable research and upgrade currency.",
	&"compute": "Compute: available capacity for active AI abilities.",
	&"energy": "Energy: resource needed to sustain the AI.",
	&"ai_integrity": "AI Integrity: the operational health of the stolen intelligence.",
	&"exposure": "Exposure: the visibility of your fictional activity.",
}

const PLAYER_STATE := preload("res://scripts/simulation/player_state.gd")

var _player: Node
var _values := {}   # resource -> value Label


func _ready() -> void:
	_player = get_node_or_null(^"/root/Player")
	if _player == null:
		push_warning("ResourceBarDisplay: Player autoload not found")
		return
	for r in PLAYER_STATE.RESOURCES:
		var item := HBoxContainer.new()
		item.name = String(r)
		item.add_theme_constant_override(&"separation", name_value_gap)
		item.tooltip_text = descriptions.get(r, "")
		item.mouse_filter = Control.MOUSE_FILTER_STOP
		var label := Label.new()
		label.text = PLAYER_STATE.LABELS[r]
		label.theme_type_variation = &"ResourceName"
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_PASS
		var value := Label.new()
		value.name = "Value"
		value.theme_type_variation = &"ResourceValueWarning" if warning_resources.has(r) else &"ResourceValue"
		value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		value.mouse_filter = Control.MOUSE_FILTER_PASS
		item.add_child(label)
		item.add_child(value)
		add_child(item)
		_values[r] = value
	_refresh()


func _process(_delta: float) -> void:
	_refresh()


## Text shown for a resource's value, e.g. "100" or "0%".
static func format_value(resource: StringName, value: float) -> String:
	var shown := str(floori(value))
	return shown + "%" if PLAYER_STATE.is_percent(resource) else shown


func _refresh() -> void:
	var s = _player.get_state()
	if s == null:   # Player hasn't created its state yet (only during start-up)
		return
	for r in _values:
		var t := format_value(r, s.get_value(r))
		if _values[r].text != t:
			_values[r].text = t
