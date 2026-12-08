extends PanelContainer
## Debug tool: a small panel for setting the player's five resources by hand.
##
## One number field per resource (Data, Compute, Energy, AI Integrity,
## Exposure). Type a value and press Enter (or click away), or use the arrows
## / mouse wheel to step it. The field shows the live value while you're not
## editing it, so Data keeps counting up with the clock.
##
## UI only: every change is written with PlayerState.set_value(), which keeps
## the value within its limits (never below 0; AI Integrity and Exposure at
## most 100%). Hidden until the "DEBUG Resources" button in the resource bar
## opens it.
##
## Extra debug items (e.g. a DebugSectorButton) can be added as children of
## this panel in the scene: they are listed below the resource fields, under
## the heading `extra_heading`.

## Step used by the arrows and mouse wheel.
@export var arrow_step: float = 1.0
## Highest value the fields offer for Data, Compute and Energy (typing a
## larger number is still allowed).
@export var soft_max: float = 10000.0
## Reason recorded in the resource history for changes made here.
@export var history_reason: String = "Debug panel"
## Heading shown above extra debug items placed under this panel in the scene.
@export var extra_heading: String = "Selected country"

const PLAYER_STATE := preload("res://scripts/simulation/player_state.gd")

var _player: Node
var _fields := {}   # resource -> SpinBox


func _ready() -> void:
	theme_type_variation = &"DebugPanel"
	_player = get_node_or_null(^"/root/Player")
	var extras := get_children()   # debug items placed under the panel in the scene
	var box := VBoxContainer.new()
	box.name = "Box"
	box.add_theme_constant_override(&"separation", 10)
	add_child(box)
	var title := Label.new()
	title.text = "DEBUG  Resources"
	title.theme_type_variation = &"DebugTitle"
	box.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 16)
	grid.add_theme_constant_override(&"v_separation", 8)
	box.add_child(grid)
	for r in PLAYER_STATE.RESOURCES:
		var name_label := Label.new()
		name_label.text = PLAYER_STATE.LABELS[r]
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(name_label)
		var field := SpinBox.new()
		field.name = String(r)
		field.min_value = 0.0
		if PLAYER_STATE.is_percent(r):
			field.max_value = PLAYER_STATE.MAX_PERCENT
			field.suffix = "%"
		else:
			field.max_value = soft_max
			field.allow_greater = true
		field.step = 1.0
		field.custom_arrow_step = arrow_step
		field.select_all_on_focus = true
		field.custom_minimum_size.x = 130
		field.tooltip_text = "Set %s (press Enter to apply)" % PLAYER_STATE.LABELS[r]
		field.value_changed.connect(_on_field_changed.bind(r))
		grid.add_child(field)
		_fields[r] = field
	if not extras.is_empty():
		var heading := Label.new()
		heading.name = "ExtraHeading"
		heading.text = extra_heading
		heading.theme_type_variation = &"DebugTitle"
		box.add_child(heading)
		for c in extras:
			c.reparent(box, false)
	if _player == null:
		push_warning("DebugResourcePanel: Player autoload not found")
		for f in _fields.values():
			f.editable = false
	_refresh()


func _process(_delta: float) -> void:
	if visible:
		_refresh()


## Shows the live values, except in a field that is being edited.
func _refresh() -> void:
	if _player == null or _player.get_state() == null:
		return
	var s = _player.get_state()
	for r in _fields:
		var f: SpinBox = _fields[r]
		if f.get_line_edit().has_focus():
			continue
		var v: float = s.get_value(r)
		if f.value != v:
			f.set_value_no_signal(v)


func _on_field_changed(value: float, resource: StringName) -> void:
	if _player == null or _player.get_state() == null:
		return
	_player.get_state().set_value(resource, value, history_reason)
