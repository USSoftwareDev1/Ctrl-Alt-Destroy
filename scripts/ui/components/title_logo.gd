extends Control
## The CTRL - ALT - DESTROY wordmark (Phase 23). "CTRL - ALT -" in near-white,
## "DESTROY" in the accent with a soft glow, Orbitron Black, wide tracking,
## framed by two thin accent rules. play_reveal() runs a short glitch-in
## (chromatic ghosts and slice jitter) that settles into the clean mark.

const T := preload("res://scripts/ui/design/ui_tokens.gd")

@export var size_px := 72
@export var show_rules := true

var _main: HBoxContainer
var _ghosts: Array[HBoxContainer] = []
var _glitch := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghosts.append(_make_row(Color(1.0, 0.25, 0.3, 0.0)))
	_ghosts.append(_make_row(Color(0.2, 0.9, 1.0, 0.0)))
	_main = _make_row(Color(0, 0, 0, 0), true)
	custom_minimum_size = _main.get_combined_minimum_size() + Vector2(0, 24 if show_rules else 0)
	queue_redraw()


func _make_row(tint: Color, real := false) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", int(size_px * 0.32))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.position = Vector2(0, 12 if show_rules else 0)
	for part in [["CTRL", T.TEXT_BRIGHT], ["-", T.CYAN_DIM.lightened(0.3)], ["ALT", T.TEXT_BRIGHT], ["-", T.CYAN_DIM.lightened(0.3)], ["DESTROY", T.CYAN]]:
		var l := Label.new()
		l.text = part[0]
		l.add_theme_font_override(&"font", T.font("display_bold"))
		l.add_theme_font_size_override(&"font_size", size_px)
		l.add_theme_color_override(&"font_color", part[1] if real else tint)
		if real and part[0] == "DESTROY":
			T.glow(l, T.CYAN, 0.45)
		row.add_child(l)
	add_child(row)
	return row


func _draw() -> void:
	if not show_rules or _main == null:
		return
	var w := _main.get_combined_minimum_size().x
	var h := _main.get_combined_minimum_size().y + 24
	var col := Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.55)
	draw_line(Vector2(0, 2), Vector2(w * 0.38, 2), col, 1.0)
	draw_rect(Rect2(0, 0, 18, 4), T.CYAN)
	draw_line(Vector2(w * 0.62, h - 2), Vector2(w, h - 2), col, 1.0)
	draw_rect(Rect2(w - 18, h - 4, 18, 4), T.CYAN)


## A short glitch-in: the mark flickers in with colour ghosts, then settles.
func play_reveal(duration := 0.9) -> void:
	var reduced := false
	var s := get_node_or_null(^"/root/UiSettings")
	if s:
		reduced = s.reduced_motion()
	if reduced:
		modulate.a = 1.0
		return
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_method(_set_glitch, 1.0, 0.0, duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "modulate:a", 1.0, duration * 0.35)


## A brief glitch burst (used for AI instability moments).
func burst(amount := 0.6, duration := 0.35) -> void:
	var s := get_node_or_null(^"/root/UiSettings")
	if s and s.reduced_motion():
		return
	var tw := create_tween()
	tw.tween_method(_set_glitch, amount, 0.0, duration)


func _set_glitch(v: float) -> void:
	_glitch = v
	var base := Vector2(0, 12 if show_rules else 0)
	var j := randf_range(-1.0, 1.0) * v * size_px * 0.12
	_main.position = base + Vector2(j * (1.0 if randf() < v else 0.0), 0)
	for i in _ghosts.size():
		var g := _ghosts[i]
		var off := (v * size_px * 0.09) * (1.0 if i == 0 else -1.0)
		g.position = base + Vector2(off + randf_range(-2, 2) * v, randf_range(-1, 1) * v * 3.0)
		for l in g.get_children():
			var col: Color = l.get_theme_color(&"font_color")
			col.a = clampf(v * 0.85, 0.0, 0.85)
			l.add_theme_color_override(&"font_color", col)
