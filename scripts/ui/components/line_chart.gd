extends Control
## A line chart in the design language (Phase 23): a title and current value,
## a faint grid with axis labels, one or two series as smooth lines with a
## soft fill under the first, and a hover readout (day and values) that
## follows the mouse. Series: [{"label", "color", "points": [[day, v], ...]}].

const T := preload("res://scripts/ui/design/ui_tokens.gd")

var title := ""
var unit := ""
var series: Array = []
## Fixed value range (y_max <= y_min = automatic).
var y_min := 0.0
var y_max := 0.0
var _hover := -1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	custom_minimum_size = Vector2(320, 190)
	mouse_exited.connect(func(): _hover = -1.0; queue_redraw())


func set_data(new_title: String, new_series: Array, new_unit := "", lo := 0.0, hi := 0.0) -> void:
	title = new_title
	series = new_series
	unit = new_unit
	y_min = lo
	y_max = hi
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover = event.position.x
		queue_redraw()


func _plot_rect() -> Rect2:
	return Rect2(Vector2(44, 40), size - Vector2(58, 84))


func _range() -> Vector4:
	var d0 := INF
	var d1 := -INF
	var v0 := INF
	var v1 := -INF
	for s in series:
		for p in s.points:
			d0 = minf(d0, p[0]); d1 = maxf(d1, p[0])
			v0 = minf(v0, p[1]); v1 = maxf(v1, p[1])
	if d0 == INF:
		return Vector4(0, 1, 0, 1)
	if y_max > y_min:
		v0 = y_min; v1 = y_max
	else:
		var pad := maxf(1.0, (v1 - v0) * 0.12)
		v0 = minf(0.0, v0) if v0 >= 0.0 else v0 - pad
		v1 += pad
	if d1 <= d0:
		d1 = d0 + 1.0
	return Vector4(d0, d1, v0, v1)


func _to_px(p: Array, r: Rect2, rg: Vector4) -> Vector2:
	return Vector2(r.position.x + (p[0] - rg.x) / (rg.y - rg.x) * r.size.x, r.end.y - (p[1] - rg.z) / (rg.w - rg.z) * r.size.y)


func _draw() -> void:
	var font := T.font("ui_bold")
	var mono := T.font("mono")
	draw_rect(Rect2(Vector2.ZERO, size), Color(T.PANEL_SUNKEN.r, T.PANEL_SUNKEN.g, T.PANEL_SUNKEN.b, 0.6))
	draw_rect(Rect2(Vector2.ZERO, size), T.LINE, false, 1.0)
	draw_string(T.font("display"), Vector2(12, 22), title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, T.CYAN_DIM.lightened(0.35))
	var r := _plot_rect()
	var rg := _range()
	# grid + y labels
	for i in 5:
		var y := r.position.y + r.size.y * i / 4.0
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(T.LINE.r, T.LINE.g, T.LINE.b, 0.55), 1.0)
		var v := rg.w - (rg.w - rg.z) * i / 4.0
		draw_string(mono, Vector2(4, y + 4), _fmt(v), HORIZONTAL_ALIGNMENT_RIGHT, 36, 10, T.TEXT_MUTED)
	draw_string(mono, Vector2(r.position.x, r.end.y + 15), "Day %d" % int(rg.x), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, T.TEXT_MUTED)
	draw_string(mono, Vector2(r.end.x - 80, r.end.y + 16), "Day %d" % int(rg.y), HORIZONTAL_ALIGNMENT_RIGHT, 80, 10, T.TEXT_MUTED)
	if series.is_empty() or series[0].points.is_empty():
		draw_string(font, r.get_center() - Vector2(90, 0), "No data yet: one sample per day", HORIZONTAL_ALIGNMENT_CENTER, 180, 13, T.TEXT_MUTED)
		return
	# series
	var vals := ""
	for si in series.size():
		var s: Dictionary = series[si]
		var col: Color = s.color
		var pts := PackedVector2Array()
		for p in s.points:
			pts.append(_to_px(p, r, rg))
		if si == 0 and pts.size() > 1:
			var poly := pts.duplicate()
			poly.append(Vector2(pts[-1].x, r.end.y))
			poly.append(Vector2(pts[0].x, r.end.y))
			draw_colored_polygon(poly, Color(col.r, col.g, col.b, 0.10))
		if pts.size() > 1:
			draw_polyline(pts, col, 2.0, true)
		draw_circle(pts[-1], 3.0, col)
		var last: float = s.points[-1][1]
		vals += ("   " if vals != "" else "") + "%s %s%s" % [s.label, _fmt(last), unit]
	draw_string(mono, Vector2(12, size.y - 6), vals, HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, 11, T.TEXT_BRIGHT)
	# hover readout
	if _hover >= r.position.x and _hover <= r.end.x:
		var day := rg.x + (_hover - r.position.x) / r.size.x * (rg.y - rg.x)
		draw_line(Vector2(_hover, r.position.y), Vector2(_hover, r.end.y), Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.5), 1.0)
		var txt := "Day %d" % int(round(day))
		for s in series:
			var best = s.points[0]
			for p in s.points:
				if absf(p[0] - day) < absf(best[0] - day):
					best = p
			txt += "  %s %s" % [s.label, _fmt(best[1])]
			draw_circle(_to_px(best, r, rg), 4.0, s.color)
		var w := mono.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 16
		var bx := clampf(_hover + 8, 0, size.x - w)
		draw_rect(Rect2(bx, r.position.y, w, 20), T.PANEL_RAISED)
		draw_rect(Rect2(bx, r.position.y, w, 20), T.CYAN_DIM, false, 1.0)
		draw_string(mono, Vector2(bx + 8, r.position.y + 14), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, T.TEXT_BRIGHT)


static func _fmt(v: float) -> String:
	if absf(v) >= 1000.0:
		return "%.1fk" % (v / 1000.0)
	if absf(v) >= 100.0:
		return "%d" % int(round(v))
	return "%.1f" % v
