extends VBoxContainer
## Shows the selected map country's fourteen attributes in the information panel.
##
## Display only: reads the country's CountryState from the WorldState autoload
## and never changes it. One row per attribute (name, value, and a 0–100 bar),
## in CountryState.ATTRIBUTES order; hovering a row shows what the attribute
## does. Hidden while no country is selected. Refreshes on selection, on every
## simulation tick, and immediately whenever WorldState reports a change to the
## shown country (so it updates even while the clock is paused).

const COUNTRY_STATE := preload("res://scripts/simulation/country_state.gd")

## Gameplay purpose of each attribute, shown as the row's tooltip.
const PURPOSES := {
	&"population_weight": "Contribution to global statistics",
	&"digitalization": "Potential for fictional AI influence",
	&"security": "Resistance to player influence",
	&"infrastructure_health": "Condition of simulated essential services: the weighted average of the country's 12 sectors (see Systems)",
	&"economic_health": "Available economic resilience",
	&"social_stability": "Ability to withstand fictional crises",
	&"government_capacity": "Strength of local opposition",
	&"research_capacity": "Contribution to counter-AI research",
	&"international_cooperation": "Ability to receive simulated assistance",
	&"recovery_capacity": "Speed of repairing damage",
	&"ai_influence": "Percentage of regional control",
	&"alert_level": "Local awareness of the player",
	&"adaptation": "Resistance to repeated player actions",
	&"offline_resilience": "Ability to remain functional without digital systems",
}

## The world map to follow (WorldMap node).
@export var map: Control
## How values are written (one decimal place by default).
@export var value_format: String = "%.1f"

var _world: Node
var _country_id := ""
var _values := {}   # attribute -> Label
var _bars := {}     # attribute -> ProgressBar


func _ready() -> void:
	_world = get_node_or_null(^"/root/WorldState")
	_build_rows()
	visible = false
	if map == null or _world == null:
		push_warning("CountryAttributesPanel: missing map or WorldState")
		return
	map.region_selected.connect(_show)
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): _refresh())
	_world.country_changed.connect(func(id, _a, _v): if id == _country_id: _refresh())
	_world.world_reset.connect(_refresh)
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods:
		mods.modifiers_changed.connect(_refresh)
	_show(map.selected_region_id)


## The attribute value text currently shown for `attribute` (for tests/tools).
func get_shown_value(attribute: StringName) -> String:
	return _values[attribute].text if _values.has(attribute) else ""


func _build_rows() -> void:
	for a in COUNTRY_STATE.ATTRIBUTES:
		var row := VBoxContainer.new()
		row.name = String(a)
		row.add_theme_constant_override(&"separation", 2)
		row.tooltip_text = PURPOSES.get(a, "")
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var name_label := Label.new()
		name_label.text = COUNTRY_STATE.LABELS[a]
		name_label.theme_type_variation = &"AttributeName"
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var value_label := Label.new()
		value_label.theme_type_variation = &"AttributeValue"
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(name_label)
		line.add_child(value_label)
		var bar := ProgressBar.new()
		bar.min_value = COUNTRY_STATE.MIN_VALUE
		bar.max_value = COUNTRY_STATE.MAX_VALUE
		bar.step = 0.0
		bar.show_percentage = false
		bar.custom_minimum_size.y = 4
		bar.theme_type_variation = &"AttributeBar"
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(line)
		row.add_child(bar)
		add_child(row)
		_values[a] = value_label
		_bars[a] = bar


func _show(country_id: String) -> void:
	_country_id = country_id
	visible = country_id != "" and _world.has_country(country_id)
	_refresh()


func _refresh() -> void:
	if not visible:
		return
	var state = _world.get_country(_country_id)
	if state == null:
		visible = false
		return
	for a in COUNTRY_STATE.ATTRIBUTES:
		var v: float = _world.get_effective_attribute(_country_id, a)   # with modifiers (e.g. offline resilience +15)
		_values[a].text = value_format % v
		_bars[a].value = v
