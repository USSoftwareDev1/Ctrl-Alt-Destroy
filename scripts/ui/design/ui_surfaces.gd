extends RefCounted
## Tactile surfaces (Phase 23, third pass): small nine-patch textures painted
## pixel by pixel so buttons, panels and cards read as physical, machined
## plates instead of flat boxes: a top-lit vertical gradient, a bevel (light
## on the upper-left edges, shadow on the lower-right), a crisp border with
## cut corners, optional corner brackets, an inner glow for hover, an accent
## bar for pressed states and a soft drop shadow underneath.
##
## Pure presentation. ThemeBuilder uses these for the whole interface; code
## that builds its own boxes can call plate() directly.

## How far the texture reaches outside the box (shadow and outer glow).
const PAD := 6

static var _cache := {}


## A plate stylebox.
##   fill, border  surface and border colours (fill alpha is kept)
##   o.cut         corner cut in pixels (default 7)
##   o.diag        cut only the top-left and bottom-right corners
##   o.state       "raised" (default), "pressed", "sunken" or "flat"
##   o.bevel       bevel strength 0..1 (default 1)
##   o.glow        inner glow colour (alpha = strength), e.g. for hover
##   o.outer_glow  outer glow colour (alpha = strength)
##   o.bar         accent bar along the bottom edge (pressed / selected)
##   o.top_bar     accent bar along the top edge
##   o.brackets    colour of the corner brackets on the cut corners
##   o.shadow      drop-shadow strength 0..1 (default 0.45)
##   o.margin      content margin on every side (default 12)
##   o.slice       nine-patch border size (default cut + 5, at least 9);
##                 smaller for thin bars
static func plate(fill: Color, border: Color, o: Dictionary = {}) -> StyleBoxTexture:
	var key := "%s|%s|%s" % [fill.to_html(), border.to_html(), str(o)]
	var tex: Texture2D = _cache.get(key)
	var cut: int = int(o.get("cut", 7))
	var m := int(o.get("slice", maxi(cut + 5, 9)))
	if tex == null:
		tex = ImageTexture.create_from_image(_paint(fill, border, o, cut, m))
		_cache[key] = tex
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		sb.set_texture_margin(side, PAD + m)
		sb.set_expand_margin(side, PAD)
	var cm: int = int(o.get("margin", 12))
	sb.set_content_margin_all(cm)
	return sb


static func clear_cache() -> void:
	_cache.clear()


static func _paint(fill: Color, border: Color, o: Dictionary, cut: int, m: int) -> Image:
	var inner := 2 * m + 6
	var w := inner + 2 * PAD
	var img := Image.create(w, w, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var diag: bool = bool(o.get("diag", false))
	var state: String = String(o.get("state", "raised"))
	var bevel: float = float(o.get("bevel", 1.0))
	var glow: Color = o.get("glow", Color(0, 0, 0, 0))
	var oglow: Color = o.get("outer_glow", Color(0, 0, 0, 0))
	var bar: Color = o.get("bar", Color(0, 0, 0, 0))
	var top_bar: Color = o.get("top_bar", Color(0, 0, 0, 0))
	var brackets: Color = o.get("brackets", Color(0, 0, 0, 0))
	var shadow: float = float(o.get("shadow", 0.45))
	var top: Color
	var bottom: Color
	match state:
		"pressed":
			top = fill.darkened(0.32)
			bottom = fill.lightened(0.05)
		"sunken":
			top = fill.darkened(0.28)
			bottom = fill.lightened(0.02)
		"flat":
			top = fill
			bottom = fill
		_:
			top = fill.lightened(0.17)
			bottom = fill.darkened(0.4)
	top.a = fill.a
	bottom.a = fill.a
	var s := float(inner)
	for y in w:
		for x in w:
			var p := Vector2(x + 0.5 - PAD, y + 0.5 - PAD)
			var r := _sdf(p, s, cut, diag)
			var d: float = r[0]
			var edge: int = r[1]   # 0 top/left/top-left cut (lit), 1 bottom/right/bottom-right (shade), 2 other cut
			var out := Color(0, 0, 0, 0)
			# drop shadow (offset down) and outer glow, outside the plate
			if shadow > 0.0:
				var ds: float = _sdf(p - Vector2(0, 2.5), s, cut, diag)[0]
				var sa := shadow * clampf(1.0 + ds / 5.0, 0.0, 1.0)
				out = _over(out, Color(0, 0, 0, sa * sa))
			if oglow.a > 0.0 and d < 0.0:
				out = _over(out, Color(oglow.r, oglow.g, oglow.b, oglow.a * exp(d / 2.2)))
			if d > -0.5:
				var cov := clampf(d + 0.5, 0.0, 1.0)
				var t := clampf(p.y / s, 0.0, 1.0)
				var c := top.lerp(bottom, t)
				# bevel: lit upper-left edges, shaded lower-right edges
				if bevel > 0.0 and state != "flat":
					var k := (1.0 - smoothstep(1.0, 4.2, d)) * bevel
					var lit := edge == 0
					if state == "pressed" or state == "sunken":
						lit = not lit
					if edge == 2:
						k *= 0.5
					c = _over(c, Color(1, 1, 1, 0.2 * k) if lit else Color(0, 0, 0, 0.5 * k))
					# machined chamfer: a crisp light line just inside the lit edges
					if lit and d > 1.5 and d < 2.6:
						c = _over(c, Color(1, 1, 1, 0.12 * bevel))
				if glow.a > 0.0:
					c = _over(c, Color(glow.r, glow.g, glow.b, glow.a * exp(-(d - 1.0) / 4.5)))
				if bar.a > 0.0 and s - p.y < 3.0 and p.x > cut * 0.5 and p.x < s - cut:
					c = _over(c, bar)
				if top_bar.a > 0.0 and p.y < 3.0 and p.x > cut and p.x < s - cut * 0.5:
					c = _over(c, top_bar)
				# border with anti-aliasing
				var bw := clampf(1.6 - d, 0.0, 1.0)
				if bw > 0.0:
					var bc := border
					if brackets.a > 0.0 and _on_bracket(p, s, cut, diag):
						bc = brackets
					c = c.lerp(Color(bc.r, bc.g, bc.b, maxf(c.a, bc.a)), bw)
				c.a *= cov
				out = _over(out, c)
			img.set_pixel(x, y, out)
	return img


## Signed distance to the cut-corner box (positive inside) and which kind of
## edge is nearest.
static func _sdf(p: Vector2, s: float, cut: int, diag: bool) -> Array:
	var ds := [p.y, p.x, s - p.y, s - p.x]
	var kinds := [0, 0, 1, 1]
	var k := 0.70710678
	var cf := float(cut)
	if cut > 0:
		ds.append((p.x + p.y - cf) * k); kinds.append(0)                  # top-left
		ds.append(((s - p.x) + (s - p.y) - cf) * k); kinds.append(1)      # bottom-right
		if not diag:
			ds.append(((s - p.x) + p.y - cf) * k); kinds.append(2)        # top-right
			ds.append((p.x + (s - p.y) - cf) * k); kinds.append(2)        # bottom-left
	var best := 0
	for i in range(1, ds.size()):
		if ds[i] < ds[best]:
			best = i
	return [ds[best], kinds[best]]


## Whether a border pixel belongs to a corner bracket (the cut corners and a
## short run of the edges next to them).
static func _on_bracket(p: Vector2, s: float, cut: int, diag: bool) -> bool:
	var run := float(cut) + 9.0
	if p.x + p.y < run + 2.0 and (p.x < run and p.y < run):
		return true
	if (s - p.x) + (s - p.y) < run + 2.0 and (s - p.x < run and s - p.y < run):
		return true
	if not diag:
		if (s - p.x) + p.y < run + 2.0 and (s - p.x < run and p.y < run):
			return true
		if p.x + (s - p.y) < run + 2.0 and (p.x < run and s - p.y < run):
			return true
	return false


static func _over(dst: Color, src: Color) -> Color:
	var a := src.a + dst.a * (1.0 - src.a)
	if a <= 0.0001:
		return Color(0, 0, 0, 0)
	var rgb := (Vector3(src.r, src.g, src.b) * src.a + Vector3(dst.r, dst.g, dst.b) * dst.a * (1.0 - src.a)) / a
	return Color(rgb.x, rgb.y, rgb.z, a)
