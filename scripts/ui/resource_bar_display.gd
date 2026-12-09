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
	if r == &"ai_integrity":
		tip += integrity_drain_text()
	if r == &"compute":
		tip += max_compute_effects_text()
	if r == &"data":
		tip += crisis_data_text()
	return tip


## The regional crisis penalty on Data income, e.g. "\nRegional crises: Data
## income −6.25% (25% of countries Strained or worse; at most −25%)"; "" if
## none.
func crisis_data_text() -> String:
	var world := get_node_or_null(^"/root/WorldState")
	if world == null:
		return ""
	var p: Dictionary = world.get_crisis_share_penalty("strained")
	if p.is_empty() or p.value == 0.0:
		return ""
	return "\nRegional crises: Data income −%s%% (%s%% of countries %s or worse; at most −%s%%)" % [str(snappedf(absf(p.value), 0.01)).trim_suffix(".0"), str(snappedf(p.share * 100.0, 0.1)).trim_suffix(".0"), p.stage, str(absf(p.max)).trim_suffix(".0")]


## The opposition's temporary effects on your max Compute, one line each,
## e.g. "\nCompute Interference: max Compute −20%, 18 h left"; "" if none.
func max_compute_effects_text() -> String:
	var mods := get_node_or_null(^"/root/Modifiers")
	var opp := get_node_or_null(^"/root/Opposition")
	if mods == null or opp == null:
		return ""
	var out := ""
	for aid in opp.get_ability_ids():
		for m in mods.get_registered("opposition_ability:" + aid):
			if String(m.stat) == "max_compute":
				out += "\n%s: max Compute %s%s, %d h left" % [opp.get_ability_definition(aid).name, "−" if float(m.value) < 0 else "+", str(absf(float(m.value))).trim_suffix(".0") + ("%" if String(m.kind) == "percent" else ""), int(m.get("hours_left", 0))]
	return out


## Active AI status effects draining AI Integrity, one line each, e.g.
## "\nNemesis Intrusion: −1 AI Integrity per hour, 18 h left (Memory Purge can
## remove it)"; "" if none.
func integrity_drain_text() -> String:
	var ab := get_node_or_null(^"/root/Abilities")
	if ab == null:
		return ""
	var out := ""
	for e in ab.get_ai_status_effects():
		for m in e.modifiers:
			if String(m.target) == "integrity_decay" and String(m.operation) == "add" and float(m.value) > 0.0:
				out += "\n%s: −%s AI Integrity per hour, %d h left%s" % [e.name, str(snappedf(float(m.value), 0.01)).trim_suffix(".0"), int(e.remaining), " (Memory Purge can remove it)" if e.negative else ""]
	return out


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
