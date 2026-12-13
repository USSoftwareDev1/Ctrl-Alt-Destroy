extends RefCounted
## Vector glyphs (Phase 23, visual-first pass): one consistent line-icon
## language for stats and resources, drawn on any CanvasItem so it stays
## crisp at every size and takes any colour. Presentation only.
##
##   draw(ci, id, centre, half_size, colour, width)
##
## Country attributes: population_weight, digitalization, security,
## infrastructure_health, economic_health, social_stability,
## government_capacity, research_capacity, international_cooperation,
## recovery_capacity, ai_influence, alert_level, adaptation,
## offline_resilience, crisis. Resources and world: data, compute, energy,
## ai_integrity, exposure, stability, collapse, influence, clock.


static func draw(ci: CanvasItem, id: String, c: Vector2, s: float, col: Color, w: float = 1.6) -> void:
	match id:
		"population_weight":
			for dx in [-0.42, 0.42]:
				var p := c + Vector2(dx * s, 0)
				ci.draw_arc(p + Vector2(0, -s * 0.38), s * 0.24, 0, TAU, 16, col, w, true)
				ci.draw_arc(p + Vector2(0, s * 0.62), s * 0.5, PI * 1.05, PI * 1.95, 14, col, w, true)
		"digitalization", "compute":
			var r := Rect2(c - Vector2(s, s) * 0.6, Vector2(s, s) * 1.2)
			ci.draw_rect(r, col, false, w)
			ci.draw_rect(r.grow(-s * 0.3), Color(col.r, col.g, col.b, col.a * 0.5), true)
			for i in 3:
				var o := (i - 1) * s * 0.38
				ci.draw_line(c + Vector2(o, -s * 0.6), c + Vector2(o, -s * 0.95), col, w)
				ci.draw_line(c + Vector2(o, s * 0.6), c + Vector2(o, s * 0.95), col, w)
				ci.draw_line(c + Vector2(-s * 0.6, o), c + Vector2(-s * 0.95, o), col, w)
				ci.draw_line(c + Vector2(s * 0.6, o), c + Vector2(s * 0.95, o), col, w)
		"security", "ai_integrity":
			var pts := PackedVector2Array([c + Vector2(0, -s * 0.95), c + Vector2(s * 0.8, -s * 0.6), c + Vector2(s * 0.7, s * 0.2), c + Vector2(0, s * 0.95), c + Vector2(-s * 0.7, s * 0.2), c + Vector2(-s * 0.8, -s * 0.6), c + Vector2(0, -s * 0.95)])
			ci.draw_polyline(pts, col, w, true)
			if id == "ai_integrity":
				ci.draw_polyline(PackedVector2Array([c + Vector2(-s * 0.32, 0), c + Vector2(-s * 0.05, s * 0.28), c + Vector2(s * 0.38, -s * 0.25)]), col, w, true)
			else:
				ci.draw_line(c + Vector2(0, -s * 0.6), c + Vector2(0, s * 0.6), Color(col.r, col.g, col.b, col.a * 0.6), w)
		"infrastructure_health":
			var top := c + Vector2(0, -s)
			ci.draw_line(top, c + Vector2(-s * 0.6, s), col, w, true)
			ci.draw_line(top, c + Vector2(s * 0.6, s), col, w, true)
			ci.draw_line(c + Vector2(-s * 0.85, -s * 0.45), c + Vector2(s * 0.85, -s * 0.45), col, w)
			ci.draw_line(c + Vector2(-s * 0.4, s * 0.25), c + Vector2(s * 0.4, s * 0.25), col, w)
			ci.draw_line(c + Vector2(-s * 0.4, s * 0.25), c + Vector2(s * 0.18, -s * 0.45), col, w * 0.8)
			ci.draw_line(c + Vector2(s * 0.4, s * 0.25), c + Vector2(-s * 0.18, -s * 0.45), col, w * 0.8)
		"economic_health":
			for i in 3:
				var h := s * (0.5 + i * 0.4)
				var x := c.x + (i - 1) * s * 0.62
				ci.draw_rect(Rect2(Vector2(x - s * 0.2, c.y + s * 0.9 - h), Vector2(s * 0.4, h)), col, false, w)
			ci.draw_line(c + Vector2(-s * 0.9, s * 0.1), c + Vector2(s * 0.85, -s * 0.85), col, w, true)
		"social_stability", "stability":
			ci.draw_line(c + Vector2(0, -s * 0.9), c + Vector2(0, s * 0.85), col, w)
			ci.draw_line(c + Vector2(-s * 0.9, -s * 0.55), c + Vector2(s * 0.9, -s * 0.55), col, w)
			for sx in [-1.0, 1.0]:
				var p := c + Vector2(sx * s * 0.75, -s * 0.55)
				ci.draw_line(p, p + Vector2(-s * 0.3, s * 0.65), col, w * 0.8)
				ci.draw_line(p, p + Vector2(s * 0.3, s * 0.65), col, w * 0.8)
				ci.draw_arc(p + Vector2(0, s * 0.65), s * 0.3, 0, PI, 10, col, w, true)
			ci.draw_line(c + Vector2(-s * 0.4, s * 0.85), c + Vector2(s * 0.4, s * 0.85), col, w)
		"government_capacity":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-s, -s * 0.35), c + Vector2(0, -s * 0.95), c + Vector2(s, -s * 0.35), c + Vector2(-s, -s * 0.35)]), col, w, true)
			for i in 4:
				var x := c.x + (i - 1.5) * s * 0.5
				ci.draw_line(Vector2(x, c.y - s * 0.2), Vector2(x, c.y + s * 0.65), col, w)
			ci.draw_line(c + Vector2(-s, s * 0.85), c + Vector2(s, s * 0.85), col, w)
		"research_capacity":
			for k in 3:
				var pts := PackedVector2Array()
				var rot := k * PI / 3.0
				for i in 25:
					var a := TAU * i / 24.0
					var e := Vector2(cos(a) * s * 0.95, sin(a) * s * 0.35)
					pts.append(c + e.rotated(rot))
				ci.draw_polyline(pts, col, w * 0.85, true)
			ci.draw_circle(c, s * 0.16, col)
		"international_cooperation":
			ci.draw_arc(c, s * 0.9, 0, TAU, 28, col, w, true)
			ci.draw_line(c + Vector2(-s * 0.9, 0), c + Vector2(s * 0.9, 0), col, w * 0.8)
			var pts := PackedVector2Array()
			for i in 17:
				var a := -PI / 2.0 + PI * i / 16.0
				pts.append(c + Vector2(cos(a) * s * 0.42, sin(a) * s * 0.9))
			ci.draw_polyline(pts, col, w * 0.8, true)
			var pts2 := PackedVector2Array()
			for i in 17:
				var a := PI / 2.0 + PI * i / 16.0
				pts2.append(c + Vector2(cos(a) * s * 0.42, sin(a) * s * 0.9))
			ci.draw_polyline(pts2, col, w * 0.8, true)
		"recovery_capacity":
			ci.draw_arc(c, s * 0.75, -PI * 0.2, PI * 1.45, 24, col, w, true)
			var tip := c + Vector2(cos(-PI * 0.2), sin(-PI * 0.2)) * s * 0.75
			ci.draw_line(tip, tip + Vector2(-s * 0.42, -s * 0.05), col, w, true)
			ci.draw_line(tip, tip + Vector2(s * 0.05, s * 0.42), col, w, true)
			ci.draw_line(c + Vector2(-s * 0.3, 0), c + Vector2(s * 0.3, 0), col, w)
			ci.draw_line(c + Vector2(0, -s * 0.3), c + Vector2(0, s * 0.3), col, w)
		"ai_influence", "influence":
			ci.draw_circle(c, s * 0.24, col)
			for k in 3:
				ci.draw_arc(c, s * (0.48 + k * 0.24), -PI * 0.3, PI * 0.3, 10, Color(col.r, col.g, col.b, col.a * (1.0 - k * 0.25)), w, true)
				ci.draw_arc(c, s * (0.48 + k * 0.24), PI * 0.7, PI * 1.3, 10, Color(col.r, col.g, col.b, col.a * (1.0 - k * 0.25)), w, true)
		"alert_level":
			ci.draw_polyline(PackedVector2Array([c + Vector2(0, -s * 0.9), c + Vector2(s * 0.95, s * 0.8), c + Vector2(-s * 0.95, s * 0.8), c + Vector2(0, -s * 0.9)]), col, w, true)
			ci.draw_line(c + Vector2(0, -s * 0.3), c + Vector2(0, s * 0.3), col, w * 1.2)
			ci.draw_circle(c + Vector2(0, s * 0.55), w * 0.8, col)
		"adaptation":
			var a := PackedVector2Array()
			var b := PackedVector2Array()
			for i in 21:
				var t := float(i) / 20.0
				var y := lerpf(-s * 0.95, s * 0.95, t)
				a.append(c + Vector2(sin(t * TAU) * s * 0.5, y))
				b.append(c + Vector2(-sin(t * TAU) * s * 0.5, y))
			ci.draw_polyline(a, col, w, true)
			ci.draw_polyline(b, col, w, true)
			for i in range(1, 5):
				var t := float(i) / 5.0
				var y := lerpf(-s * 0.95, s * 0.95, t)
				var x := sin(t * TAU) * s * 0.5
				ci.draw_line(c + Vector2(-x, y), c + Vector2(x, y), Color(col.r, col.g, col.b, col.a * 0.6), w * 0.7)
		"offline_resilience":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.45, -s * 0.35), Vector2(s * 0.9, s * 0.7)), col, false, w)
			ci.draw_line(c + Vector2(-s * 0.2, -s * 0.35), c + Vector2(-s * 0.2, -s * 0.85), col, w)
			ci.draw_line(c + Vector2(s * 0.2, -s * 0.35), c + Vector2(s * 0.2, -s * 0.85), col, w)
			ci.draw_line(c + Vector2(0, s * 0.35), c + Vector2(0, s * 0.9), col, w)
			ci.draw_line(c + Vector2(-s * 0.9, s * 0.9), c + Vector2(s * 0.9, -s * 0.9), Color(col.r, col.g, col.b, col.a * 0.9), w)
		"crisis", "collapse":
			ci.draw_arc(c, s * 0.9, 0, TAU, 28, col, w, true)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-s * 0.1, -s * 0.9), c + Vector2(s * 0.15, -s * 0.25), c + Vector2(-s * 0.2, s * 0.1), c + Vector2(s * 0.1, s * 0.9)]), col, w, true)
		"data":
			for k in 3:
				var y := c.y + (k - 1) * s * 0.55
				ci.draw_arc(Vector2(c.x, y - s * 0.12), s * 0.8, PI, TAU, 16, col, w, true)
				ci.draw_arc(Vector2(c.x, y + s * 0.12), s * 0.8, 0, PI, 16, col, w * 0.7, true)
			ci.draw_line(c + Vector2(-s * 0.8, -s * 0.67), c + Vector2(-s * 0.8, s * 0.67), col, w)
			ci.draw_line(c + Vector2(s * 0.8, -s * 0.67), c + Vector2(s * 0.8, s * 0.67), col, w)
		"energy":
			ci.draw_polyline(PackedVector2Array([c + Vector2(s * 0.25, -s * 0.95), c + Vector2(-s * 0.45, s * 0.1), c + Vector2(s * 0.1, s * 0.1), c + Vector2(-s * 0.25, s * 0.95), c + Vector2(s * 0.5, -s * 0.15), c + Vector2(-s * 0.05, -s * 0.15), c + Vector2(s * 0.25, -s * 0.95)]), col, w, true)
		"exposure":
			var top := PackedVector2Array()
			var bot := PackedVector2Array()
			for i in 17:
				var t := float(i) / 16.0
				var x := lerpf(-s, s, t)
				top.append(c + Vector2(x, -sin(t * PI) * s * 0.6))
				bot.append(c + Vector2(x, sin(t * PI) * s * 0.6))
			ci.draw_polyline(top, col, w, true)
			ci.draw_polyline(bot, col, w, true)
			ci.draw_arc(c, s * 0.32, 0, TAU, 16, col, w, true)
			ci.draw_circle(c, s * 0.12, col)
		"clock":
			ci.draw_arc(c, s * 0.9, 0, TAU, 28, col, w, true)
			ci.draw_line(c, c + Vector2(0, -s * 0.55), col, w)
			ci.draw_line(c, c + Vector2(s * 0.42, s * 0.2), col, w)
		_:
			ci.draw_circle(c, s * 0.4, col)


## All glyph ids, for baking.
const ALL := ["population_weight", "digitalization", "security", "infrastructure_health", "economic_health",
	"social_stability", "government_capacity", "research_capacity", "international_cooperation",
	"recovery_capacity", "ai_influence", "alert_level", "adaptation", "offline_resilience", "crisis",
	"data", "compute", "energy", "ai_integrity", "exposure", "stability", "collapse", "influence", "clock"]

static var _baked := {}   # px -> {id: Texture2D} (white; tint where drawn)


## White glyph textures for inline use in rich text (RichTextLabel.add_image
## with a colour), baked once per size in an offscreen viewport. Returns {}
## without a renderer (headless): callers keep their text.
static func bake(host: Node, px: int = 32) -> Dictionary:
	if _baked.has(px):
		return _baked[px]
	if DisplayServer.get_name() == "headless" or host == null or not host.is_inside_tree():
		return {}
	var vp := SubViewport.new()
	vp.size = Vector2i(px * ALL.size(), px)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var canvas := Control.new()
	canvas.size = Vector2(vp.size)
	canvas.draw.connect(func():
		for i in ALL.size():
			draw(canvas, ALL[i], Vector2(px * i + px / 2.0, px / 2.0), px * 0.34, Color.WHITE, maxf(1.6, px / 14.0)))
	vp.add_child(canvas)
	host.add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var out := {}
	if is_instance_valid(vp):
		var img := vp.get_texture().get_image()
		if img and not img.is_empty():
			for i in ALL.size():
				out[ALL[i]] = ImageTexture.create_from_image(img.get_region(Rect2i(px * i, 0, px, px)))
		vp.queue_free()
	if not out.is_empty():
		_baked[px] = out
	return out


## The glyph that best pictures a stat or effect described in words.
static func for_text(text: String) -> String:
	var t := text.to_lower()
	for pair in [["data", "data"], ["compute", "compute"], ["energy", "energy"], ["upkeep", "energy"], ["integrity", "ai_integrity"],
			["exposure", "exposure"], ["trace", "exposure"], ["awareness", "exposure"], ["influence", "influence"], ["spread", "influence"],
			["stability", "stability"], ["recover", "recovery_capacity"], ["research", "clock"], ["cooldown", "clock"], ["hour", "clock"],
			["security", "security"], ["crisis", "crisis"], ["collapse", "collapse"], ["damage", "crisis"], ["health", "infrastructure_health"],
			["sector", "infrastructure_health"], ["budget", "government_capacity"], ["coalition", "government_capacity"]]:
		if t.contains(pair[0]):
			return pair[1]
	return "digitalization"
