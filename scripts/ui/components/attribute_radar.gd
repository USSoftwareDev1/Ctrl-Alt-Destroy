extends Control
## A radar chart of a country's key attributes (Phase 23, visual-first pass):
## one spoke per attribute with its glyph at the tip, concentric rings at 25 /
## 50 / 75 / 100, and the country's profile as a filled, glowing polygon that
## eases toward new values. Hover a spoke's glyph for its name and value.
## Presentation only.

const GLYPHS := preload("res://scripts/ui/design/ui_glyphs.gd")
const LABELS := preload("res://scripts/simulation/country_state.gd")

var _values := {}      # attribute -> target value (0..100)
var _shown := {}       # attribute -> value being drawn (eases toward target)
var _order: Array = []


func _init() -> void:
	custom_minimum_size = Vector2(0, 228)
	mouse_filter = Control.MOUSE_FILTER_PASS


func set_values(vals: Dictionary) -> void:
	_values = vals
	if _order.is_empty() or _order.size() != vals.size():
		_order = vals.keys()
		for k in _order:
			_shown[k] = float(vals[k])
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	var moving := false
	for k in _order:
		var target := float(_values.get(k, 0.0))
		var cur := float(_shown.get(k, target))
		if absf(cur - target) > 0.05:
			_shown[k] = lerpf(cur, target, clampf(delta * 6.0, 0.0, 1.0))
			moving = true
		else:
			_shown[k] = target
	if moving:
		queue_redraw()
	else:
		set_process(false)


func _centre() -> Vector2:
	return Vector2(size.x / 2.0, size.y / 2.0 + 4.0)


func _radius() -> float:
	return minf(size.x * 0.5 - 34.0, size.y * 0.5 - 26.0)


func _spoke(i: int) -> Vector2:
	var a := -PI / 2.0 + TAU * i / maxf(1, _order.size())
	return Vector2(cos(a), sin(a))


func _draw() -> void:
	var n := _order.size()
	if n < 3:
		return
	var c := _centre()
	var r := _radius()
	var line := UiTokens.LINE
	# rings and spokes
	for k in [0.25, 0.5, 0.75, 1.0]:
		var ring := PackedVector2Array()
		for i in n + 1:
			ring.append(c + _spoke(i % n) * r * k)
		draw_polyline(ring, Color(line.r, line.g, line.b, 0.5 if k < 1.0 else 0.9), 1.0, true)
	for i in n:
		draw_line(c, c + _spoke(i) * r, Color(line.r, line.g, line.b, 0.6), 1.0, true)
	# the country's profile
	var poly := PackedVector2Array()
	for i in n:
		var v := clampf(float(_shown.get(_order[i], 0.0)) / 100.0, 0.0, 1.0)
		poly.append(c + _spoke(i) * r * maxf(v, 0.02))
	var acc := UiTokens.CYAN
	draw_colored_polygon(poly, Color(acc.r, acc.g, acc.b, 0.16))
	var closed := poly.duplicate()
	closed.append(poly[0])
	draw_polyline(closed, Color(acc.r, acc.g, acc.b, 0.25), 5.0, true)
	draw_polyline(closed, acc, 1.8, true)
	for p in poly:
		draw_circle(p, 3.2, acc.lightened(0.4))
	# glyphs at the tips
	for i in n:
		var tip := c + _spoke(i) * (r + 18.0)
		GLYPHS.draw(self, String(_order[i]), tip, 9.0, UiTokens.TEXT_DIM.lightened(0.15), 1.5)


func _get_tooltip(at: Vector2) -> String:
	var n := _order.size()
	if n < 3:
		return ""
	var c := _centre()
	var r := _radius()
	for i in n:
		var tip := c + _spoke(i) * (r + 18.0)
		if at.distance_to(tip) < 16.0:
			var a: StringName = _order[i]
			return "%s  ·  %.0f" % [LABELS.LABELS.get(a, String(a)), float(_values.get(a, 0.0))]
	return "Country profile"
