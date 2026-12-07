extends Button
## Pauses and resumes the simulation clock, drawn like a media player button.
##
## While the clock runs it shows a pause symbol (two vertical bars); while the
## clock is paused it shows a play symbol (a sideways triangle). The symbol is
## drawn in code in the theme's button text colours, so it turns green on hover
## and while paused, like the other buttons.
##
## UI only: it asks SimClock to pause or resume and shows the clock's state.

## Tooltip shown while the clock is running.
@export var pause_text: String = "Pause"
## Tooltip shown while the clock is paused.
@export var resume_text: String = "Resume"
## Height of the symbol in pixels.
@export_range(4.0, 64.0, 1.0) var icon_size: float = 12.0

var _clock: Node


func _ready() -> void:
	toggle_mode = true
	text = ""
	_clock = get_node_or_null(^"/root/SimClock")
	if _clock == null:
		disabled = true
		push_warning("PauseButton: SimClock autoload not found")
		return
	toggled.connect(_on_toggled)
	_clock.paused_changed.connect(_on_paused_changed)
	_on_paused_changed(_clock.paused)


func _on_toggled(pressed: bool) -> void:
	_clock.set_paused(pressed)


func _on_paused_changed(is_paused: bool) -> void:
	set_pressed_no_signal(is_paused)
	tooltip_text = resume_text if is_paused else pause_text
	queue_redraw()


## True when the button is showing the play symbol (clock paused).
func shows_play_icon() -> bool:
	return button_pressed


func _draw() -> void:
	var color := _icon_color()
	var c := size / 2.0
	var s := icon_size
	if shows_play_icon():
		# Sideways triangle, nudged right so it looks centred.
		var w := s * 0.9
		var left := c.x - w * 0.45
		draw_colored_polygon(PackedVector2Array([
			Vector2(left, c.y - s / 2.0),
			Vector2(left + w, c.y),
			Vector2(left, c.y + s / 2.0),
		]), color)
	else:
		# Two vertical bars.
		var bar := s * 0.3
		var gap := s * 0.3
		var top := c.y - s / 2.0
		var x0 := c.x - gap / 2.0 - bar
		draw_rect(Rect2(x0, top, bar, s), color)
		draw_rect(Rect2(c.x + gap / 2.0, top, bar, s), color)


func _icon_color() -> Color:
	match get_draw_mode():
		DRAW_PRESSED:
			return get_theme_color(&"font_pressed_color")
		DRAW_HOVER:
			return get_theme_color(&"font_hover_color")
		DRAW_HOVER_PRESSED:
			return get_theme_color(&"font_hover_pressed_color")
		DRAW_DISABLED:
			return get_theme_color(&"font_disabled_color")
	return get_theme_color(&"font_color")
