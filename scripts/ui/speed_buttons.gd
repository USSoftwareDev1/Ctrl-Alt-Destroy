extends HBoxContainer
## Row of simulation speed buttons (1×, 2×, 4× by default).
##
## One button is created for each speed in SimClock.speed_options, which comes
## from config/sim_clock_config.tres. The button for the current speed stays lit.
## UI only: it asks SimClock to change speed and shows the clock's current speed.

## Smallest width of each speed button, in pixels.
@export var button_min_width: float = 34.0

var _clock: Node
var _group := ButtonGroup.new()


func _ready() -> void:
	_clock = get_node_or_null(^"/root/SimClock")
	if _clock == null:
		push_warning("SpeedButtons: SimClock autoload not found")
		return
	for value in _clock.speed_options:
		var b := Button.new()
		b.text = _clock.format_speed(value)
		b.tooltip_text = "Simulation speed %s" % b.text
		b.toggle_mode = true
		b.button_group = _group
		b.theme_type_variation = &"HeaderButton"
		b.custom_minimum_size.x = button_min_width
		b.focus_mode = Control.FOCUS_NONE
		b.set_meta(&"speed", value)
		b.pressed.connect(_clock.set_speed.bind(value))
		add_child(b)
	_clock.speed_changed.connect(_on_speed_changed)
	_on_speed_changed(_clock.speed)


func _on_speed_changed(value: float) -> void:
	for b in _group.get_buttons():
		b.set_pressed_no_signal(is_equal_approx(b.get_meta(&"speed"), value))
