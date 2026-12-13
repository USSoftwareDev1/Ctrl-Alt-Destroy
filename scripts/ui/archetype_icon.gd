extends Control
## An archetype's emblem (Step 383; Phase 23 third pass), UI only: a machined
## medallion in the archetype's colour. A bevelled metal ring lit from the
## upper left with engraved ticks, a recessed glass disc glowing from within
## and the archetype's sigil (icon.shape) drawn as layered light with a gloss
## highlight. No background: the emblem sits directly on its card.
##
## If a rendered emblem exists (icon.image, or
## res://assets/icons/archetypes/<id>.png), it is shown floating over the
## medallion instead of the drawn sigil.

var shape := "circle"
var color := Color.WHITE
var image: Texture2D
## Hover / selection lift (0..1), set by the card.
var lit := 0.0:
	set(v):
		lit = v
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(150, 150)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_icon(icon: Dictionary, id: String = "") -> void:
	shape = String(icon.get("shape", "circle"))
	color = Color.from_string(String(icon.get("color", "#ffffff")), Color.WHITE)
	var path := String(icon.get("image", ""))
	if path == "" and id != "":
		path = "res://assets/icons/archetypes/%s.png" % id
	image = load(path) if path != "" and ResourceLoader.exists(path) else null
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var R := minf(size.x, size.y) * 0.46
	var light := Vector2(-0.6, -0.8)
	# outer glow and contact shadow
	for k in 4:
		draw_circle(c, R * (1.18 - k * 0.05), Color(color.r, color.g, color.b, (0.025 + 0.02 * lit) * (k + 1)))
	draw_circle(c + Vector2(0, R * 0.08), R * 1.0, Color(0, 0, 0, 0.45))
	# bevelled metal ring: 72 segments shaded by how they face the light
	var metal := Color(0.16, 0.18, 0.2)
	var n := 72
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var dir := Vector2(cos((a0 + a1) * 0.5), sin((a0 + a1) * 0.5))
		var f := dir.dot(light)
		var col := metal.lightened(f * 0.55) if f > 0.0 else metal.darkened(-f * 0.6)
		var p := PackedVector2Array([c + Vector2(cos(a0), sin(a0)) * R, c + Vector2(cos(a1), sin(a1)) * R,
			c + Vector2(cos(a1), sin(a1)) * R * 0.8, c + Vector2(cos(a0), sin(a0)) * R * 0.8])
		draw_colored_polygon(p, col)
	# engraved ticks on the ring
	for i in 60:
		var a := TAU * i / 60.0
		var d := Vector2(cos(a), sin(a))
		var long := i % 5 == 0
		draw_line(c + d * R * (0.86 if long else 0.89), c + d * R * 0.95, Color(0, 0, 0, 0.55), 1.4 if long else 1.0, true)
	draw_arc(c, R, 0, TAU, 96, Color(0, 0, 0, 0.7), 1.2, true)
	draw_arc(c, R * 0.995, PI * 1.05, PI * 1.75, 40, Color(1, 1, 1, 0.35), 1.2, true)
	# recessed glass disc with an inner shadow and a coloured core
	var disc := R * 0.8
	draw_circle(c, disc, Color(0.02, 0.025, 0.03))
	for k in 6:
		var t := float(k) / 6.0
		draw_circle(c, disc * (1.0 - t * 0.85), Color(color.r, color.g, color.b, 0.035 + t * 0.03 + lit * 0.02))
	draw_arc(c + Vector2(0, -1.5), disc - 1.0, PI * 1.0, PI * 2.0, 48, Color(0, 0, 0, 0.6), 3.0, true)
	draw_arc(c, disc, 0, TAU, 96, Color(color.r, color.g, color.b, 0.75), 1.6, true)
	if image:
		var s := R * 2.05
		draw_texture_rect(image, Rect2(c - Vector2(s, s) / 2.0, Vector2(s, s)), false)
		return
	# the sigil, drawn as light: a wide soft pass, then the solid core
	var rad := disc * 0.6
	_sigil(c, rad * 1.06, Color(color.r, color.g, color.b, 0.22 + lit * 0.1))
	_sigil(c, rad, color.lightened(0.08 + lit * 0.1))
	# gloss: the glass catches the light on its upper half
	var gloss := PackedVector2Array()
	for i in 25:
		var a := PI + PI * i / 24.0
		gloss.append(c + Vector2(cos(a) * disc * 0.86, sin(a) * disc * 0.62 - disc * 0.14))
	draw_colored_polygon(gloss, Color(1, 1, 1, 0.07))


func _sigil(c: Vector2, rad: float, col: Color) -> void:
	var hole := Color(0.03, 0.035, 0.04)
	match shape:
		"hexagon":   # war crest: a hexagon with six blades
			for i in 6:
				var a := PI / 6.0 + TAU * i / 6.0
				var d := Vector2(cos(a), sin(a))
				var t := Vector2(-d.y, d.x)
				_fill(PackedVector2Array([c + d * rad * 0.62 + t * rad * 0.2, c + d * rad * 1.08, c + d * rad * 0.62 - t * rad * 0.2]), col.darkened(0.1))
			_fill(_ngon(c, rad * 0.7, 6, PI / 6.0), col)
			_fill(_ngon(c, rad * 0.44, 6, PI / 6.0), hole)
			_fill(_ngon(c, rad * 0.24, 6, PI / 6.0), col.lightened(0.3))
		"ghost":   # a featureless mask with slanted eye slits
			var mask := PackedVector2Array()
			for i in 33:
				var a := TAU * i / 32.0
				var r := rad * (0.78 if sin(a) < 0.0 else 0.9)
				mask.append(c + Vector2(cos(a) * rad * 0.68, sin(a) * r - rad * 0.05))
			_fill(mask, col)
			for sx in [-1.0, 1.0]:
				var e := c + Vector2(sx * rad * 0.28, -rad * 0.12)
				draw_colored_polygon(PackedVector2Array([e + Vector2(-sx * rad * 0.2, -rad * 0.02), e + Vector2(sx * rad * 0.16, -rad * 0.1), e + Vector2(sx * rad * 0.12, rad * 0.06), e + Vector2(-sx * rad * 0.16, rad * 0.06)]), hole)
			draw_line(c + Vector2(0, rad * 0.1), c + Vector2(0, rad * 0.6), Color(hole.r, hole.g, hole.b, 0.5), maxf(1.5, rad * 0.04), true)
		"brain":   # the all-seeing eye
			var eye := PackedVector2Array()
			for i in 25:
				var t := float(i) / 24.0
				eye.append(c + Vector2(lerpf(-rad, rad, t), -sin(t * PI) * rad * 0.55))
			for i in range(1, 24):
				var t := 1.0 - float(i) / 24.0
				eye.append(c + Vector2(lerpf(-rad, rad, t), sin(t * PI) * rad * 0.55))
			_fill(eye, col)
			draw_circle(c, rad * 0.42, hole)
			draw_circle(c, rad * 0.32, col.lightened(0.15))
			draw_circle(c, rad * 0.14, hole)
			draw_circle(c + Vector2(-rad * 0.1, -rad * 0.1), rad * 0.06, Color(1, 1, 1, 0.8))
			for i in 7:
				var a := -PI * 0.15 - PI * 0.7 * i / 6.0
				var d := Vector2(cos(a), sin(a))
				draw_line(c + d * rad * 0.72, c + d * rad * 0.98, col, maxf(1.5, rad * 0.05), true)
		"star":   # a star broken into drifting shards
			for i in 5:
				var a := -PI / 2.0 + TAU * i / 5.0
				var d := Vector2(cos(a), sin(a))
				var off := d * rad * 0.1
				var l := -PI / 2.0 + TAU * (i - 0.5) / 5.0
				var r := -PI / 2.0 + TAU * (i + 0.5) / 5.0
				_fill(PackedVector2Array([c + off, c + off + Vector2(cos(l), sin(l)) * rad * 0.4, c + off + d * rad * 1.05, c + off + Vector2(cos(r), sin(r)) * rad * 0.4]), col if i % 2 == 0 else col.darkened(0.15))
			draw_circle(c, rad * 0.12, col.lightened(0.4))
		"sphere":   # an armoured core: octagon plating with bolts
			_fill(_ngon(c, rad, 8, PI / 8.0), col.darkened(0.15))
			_fill(_ngon(c, rad * 0.78, 8, PI / 8.0), hole)
			_fill(_ngon(c, rad * 0.62, 8, PI / 8.0), col)
			draw_circle(c, rad * 0.26, hole)
			draw_circle(c, rad * 0.16, col.lightened(0.35))
			for i in 8:
				var a := PI / 8.0 + TAU * i / 8.0
				draw_circle(c + Vector2(cos(a), sin(a)) * rad * 0.89, maxf(1.5, rad * 0.05), hole)
		_:
			draw_circle(c, rad, col)


# A polygon lit from the top: lighter at the top, darker at the bottom.
func _fill(pts: PackedVector2Array, col: Color) -> void:
	var top := INF
	var bot := -INF
	for q in pts:
		top = minf(top, q.y)
		bot = maxf(bot, q.y)
	var cols := PackedColorArray()
	for q in pts:
		var t := clampf((q.y - top) / maxf(1.0, bot - top), 0.0, 1.0)
		var k := col.lightened(0.28).lerp(col.darkened(0.3), t)
		k.a = col.a
		cols.append(k)
	draw_polygon(pts, cols)


func _ngon(c: Vector2, rad: float, n: int, rot: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := rot + TAU * i / n
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	return pts


func _poly(c: Vector2, rad: float, n: int, rot: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in n:
		var a := rot + TAU * i / n
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	draw_colored_polygon(pts, col)
