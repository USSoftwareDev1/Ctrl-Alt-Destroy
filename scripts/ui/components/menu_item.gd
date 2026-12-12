extends Button
## A main-menu entry (Phase 23): "01  CONTINUE" left-aligned in Orbitron, with
## a hint line underneath. On hover an accent bar slides in from the left, the
## text brightens and shifts slightly right; pressing flashes it.

const T := preload("res://scripts/ui/design/ui_tokens.gd")
const M := preload("res://scripts/ui/design/ui_motion.gd")

@export var index := "01"
@export var hint := ""

var _hover := 0.0
var _title: Label
var _hint_label: Label
var _index_label: Label


func _ready() -> void:
	flat = true
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(460, 62)
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var label_text := text
	text = ""
	_index_label = T.label(index, 13, T.CYAN_DIM.lightened(0.25), "mono")
	_index_label.position = Vector2(26, 12)
	add_child(_index_label)
	_title = T.label(label_text.to_upper(), 22, T.TEXT, "display_bold")
	_title.position = Vector2(64, 4)
	add_child(_title)
	_hint_label = T.label(hint, 14, T.TEXT_MUTED, "ui_medium")
	_hint_label.position = Vector2(65, 36)
	add_child(_hint_label)
	for l in [_index_label, _title, _hint_label]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))
	focus_entered.connect(_set_hover.bind(true))
	focus_exited.connect(_set_hover.bind(false))
	pressed.connect(func(): M.flash(self))
	_apply_disabled()


## The visible title text (the Button's own text is moved into a label).
func get_title() -> String:
	return _title.text if _title else text


func set_disabled_state(off: bool) -> void:
	disabled = off
	_apply_disabled()


func _apply_disabled() -> void:
	if _title == null:
		return
	_title.add_theme_color_override(&"font_color", T.TEXT_MUTED if disabled else T.TEXT)
	mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND


func _set_hover(on: bool) -> void:
	if disabled:
		return
	var tw := M.tween(self)
	tw.tween_method(_apply_hover, _hover, 1.0 if on else 0.0, M.dur(M.STANDARD if on else M.FAST))


func _apply_hover(v: float) -> void:
	_hover = v
	_title.position.x = 64 + 8 * v
	_title.add_theme_color_override(&"font_color", T.TEXT.lerp(T.TEXT_BRIGHT, v))
	_hint_label.add_theme_color_override(&"font_color", T.TEXT_MUTED.lerp(T.TEXT_DIM, v))
	_index_label.add_theme_color_override(&"font_color", T.CYAN_DIM.lightened(0.25).lerp(T.CYAN, v))
	queue_redraw()


func _draw() -> void:
	var h := size.y
	# hover wash and accent bar
	if _hover > 0.0:
		var w := size.x * _hover
		draw_rect(Rect2(0, 0, w, h), Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.06 * _hover))
		draw_rect(Rect2(0, 6, 3, h - 12), Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, _hover))
		draw_line(Vector2(0, h - 1), Vector2(w, h - 1), Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.35 * _hover), 1.0)
	else:
		draw_rect(Rect2(0, 6, 1, h - 12), Color(T.LINE.r, T.LINE.g, T.LINE.b, 0.9))
