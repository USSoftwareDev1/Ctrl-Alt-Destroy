extends Control
## An archetype's icon (Step 383), UI only: a simple glowing shape in the
## archetype's colour on a dark tile, drawn from its data (icon.shape,
## icon.color). If icon.image names an existing image, that is shown instead.

var shape := "circle"
var color := Color.WHITE
var image: Texture2D


func _init() -> void:
	custom_minimum_size = Vector2(96, 96)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_icon(icon: Dictionary) -> void:
	shape = String(icon.get("shape", "circle"))
	color = Color.from_string(String(icon.get("color", "#ffffff")), Color.WHITE)
	var path := String(icon.get("image", ""))
	image = load(path) if path != "" and ResourceLoader.exists(path) else null
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(0.05, 0.06, 0.07))
	if image:
		draw_texture_rect(image, r, false)
		return
	var c := size / 2.0
	var rad := minf(size.x, size.y) * 0.32
	draw_circle(c, rad * 1.35, Color(color, 0.12))
	match shape:
		"hexagon":
			_poly(c, rad, 6, PI / 6.0, color)
			_poly(c, rad * 0.55, 6, PI / 6.0, Color(0.05, 0.06, 0.07))
			draw_circle(c, rad * 0.22, color)
		"ghost":
			var pts := PackedVector2Array()
			for i in 13:
				var a := PI + PI * i / 12.0
				pts.append(c + Vector2(cos(a), sin(a)) * rad + Vector2(0, -rad * 0.2))
			for i in 7:
				var x := c.x + rad - 2.0 * rad * i / 6.0
				pts.append(Vector2(x, c.y + rad * (0.95 if i % 2 == 0 else 0.7)))
			draw_colored_polygon(pts, Color(color, 0.85))
			draw_circle(c + Vector2(-rad * 0.35, -rad * 0.25), rad * 0.13, Color(0.05, 0.06, 0.07))
			draw_circle(c + Vector2(rad * 0.35, -rad * 0.25), rad * 0.13, Color(0.05, 0.06, 0.07))
		"brain":
			for p in [Vector2(-0.45, -0.25), Vector2(0.45, -0.25), Vector2(-0.5, 0.3), Vector2(0.5, 0.3), Vector2(0, -0.5), Vector2(0, 0.35)]:
				draw_circle(c + p * rad, rad * 0.45, Color(color, 0.8))
			draw_line(c + Vector2(0, -rad * 0.9), c + Vector2(0, rad * 0.8), Color(0.05, 0.06, 0.07), 3.0)
		"star":
			var pts := PackedVector2Array()
			for i in 10:
				var a := -PI / 2.0 + TAU * i / 10.0
				pts.append(c + Vector2(cos(a), sin(a)) * (rad if i % 2 == 0 else rad * 0.42))
			draw_colored_polygon(pts, color)
		"sphere":
			draw_circle(c, rad, Color(color, 0.85))
			draw_arc(c, rad * 0.62, 0, TAU, 40, Color(0.05, 0.06, 0.07), 3.0)
			draw_circle(c, rad * 0.25, Color(0.05, 0.06, 0.07))
		_:
			draw_circle(c, rad, color)


func _poly(c: Vector2, rad: float, n: int, rot: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in n:
		var a := rot + TAU * i / n
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	draw_colored_polygon(pts, col)
