extends HBoxContainer
## Shows the player's five resources in the resource bar:
## Data, Compute, Energy, AI Integrity and Exposure.
##
## Display only: reads the Player global's PlayerState and never changes it.
## Each resource is a name followed by its value; percentage resources get a
## "%". Values are shown rounded down, so the bar never shows more than you
## have. A resource with a maximum (listed in resource_limits) shows it after a
## slash, e.g. Compute "100 / 110", AI Integrity "100% / 110%". Resources listed in warning_resources
## (Exposure) use the red warning style, and the rest use green. Hovering a resource explains it.
##
## After the resources, separated by a thin divider, it shows the global AI
## influence: every country's AI influence averaged by population weight
## (WorldState.get_global_ai_influence()), as a percentage with one decimal,
## rounded down, in magenta like the map's AI influence overlay.
##
## The bar re-reads the values every frame, so any change, from any system
## and even while paused, shows on the next frame. Reading doesn't advance the
## simulation, so frame rate never affects gameplay.

## Resources drawn in the red warning style (ones you want to keep low).
@export var warning_resources: Array[StringName] = [&"exposure"]
## Resources shown with their maximum: resource -> the PlayerState limit.
@export var resource_limits := {&"compute": &"max_compute", &"ai_integrity": &"max_ai_integrity"}
## Space between a resource's name and its value, in pixels.
@export var name_value_gap: int = 8
## Tooltip for each resource.
@export var descriptions := {
	&"data": "Data: spendable research and upgrade currency.",
	&"compute": "Compute: available capacity for active AI abilities (current / maximum).",
	&"energy": "Energy: resource needed to sustain the AI.",
	&"ai_integrity": "AI Integrity: the operational health of the stolen intelligence.",
	&"exposure": "Exposure: the visibility of your fictional activity.",
}
## Label shown for the global AI influence.
@export var influence_label: String = "Global AI influence"
## Tooltip for the global AI influence.
@export var influence_description: String = "Global AI influence: every country's AI influence averaged by population weight."

const PLAYER_STATE := preload("res://scripts/simulation/player_state.gd")

var _player: Node
var _world: Node
var _values := {}   # resource -> value Label
var _influence_value: Label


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
	_world = get_node_or_null(^"/root/WorldState")
	if _world:
		var divider := VSeparator.new()
		divider.name = "Divider"
		divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(divider)
		var item := HBoxContainer.new()
		item.name = "global_influence"
		item.add_theme_constant_override(&"separation", name_value_gap)
		item.tooltip_text = influence_description
		item.mouse_filter = Control.MOUSE_FILTER_STOP
		var label := Label.new()
		label.text = influence_label
		label.theme_type_variation = &"ResourceName"
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_PASS
		_influence_value = Label.new()
		_influence_value.name = "Value"
		_influence_value.theme_type_variation = &"ResourceValueInfluence"
		_influence_value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_influence_value.mouse_filter = Control.MOUSE_FILTER_PASS
		item.add_child(label)
		item.add_child(_influence_value)
		add_child(item)
	else:
		push_warning("ResourceBarDisplay: WorldState autoload not found; no global influence shown")
	_refresh()


func _process(_delta: float) -> void:
	_refresh()


## Text shown for a resource's value, e.g. "100" or "0%".
static func format_value(resource: StringName, value: float) -> String:
	var shown := str(floori(value))
	return shown + "%" if PLAYER_STATE.is_percent(resource) else shown


## Text shown for the global AI influence, e.g. "12.3%" (rounded down to one
## decimal, so it never shows more than there is).
static func format_influence(value: float) -> String:
	return "%.1f%%" % (floorf(clampf(value, 0.0, 100.0) * 10.0 + 1e-9) / 10.0)


## A resource's tooltip: its description, plus any conflict whose condition
## watches it (e.g. Compute: "Compute Exhaustion: inactive. Ability strength
## −20% while Compute is below 10% of max Compute").
func tooltip_for(r: StringName) -> String:
	var tip: String = descriptions.get(r, "")
	var anti := get_node_or_null(^"/root/AntiSynergies")
	if anti:
		for cid in anti.get_conflicts_for_resource(String(r)):
			var c: Dictionary = anti.get_definition(cid)
			tip += "\n%s: %s. %s" % [c.name, "ACTIVE" if anti.is_active(cid) else "inactive", c.result]
	return tip


func _refresh() -> void:
	for r in _values:
		var item: Control = _values[r].get_parent()
		var tip := tooltip_for(r)
		if item.tooltip_text != tip:
			item.tooltip_text = tip
	if _influence_value and _world.get_country_count() > 0:
		var ti := format_influence(_world.get_global_ai_influence())
		if _influence_value.text != ti:
			_influence_value.text = ti
	var s = _player.get_state()
	if s == null:   # Player hasn't created its state yet (only during start-up)
		return
	for r in _values:
		var t := format_value(r, s.get_value(r))
		if resource_limits.has(r):
			t += " / " + format_value(resource_limits[r], s.get_value(resource_limits[r])) + ("%" if PLAYER_STATE.is_percent(r) else "")
		if _values[r].text != t:
			_values[r].text = t
