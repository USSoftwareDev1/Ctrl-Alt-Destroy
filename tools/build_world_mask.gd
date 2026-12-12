extends SceneTree
## Builds res://assets/world_mask.png: an equirectangular land mask (white land
## on black, lon −180..180, lat 90..−90) rasterised from data/world/countries.json.
## Used by the menu globe and the world map shader (Phase 23).
## Run: godot --headless --path . --script res://tools/build_world_mask.gd

const W := 2048
const H := 1024


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/countries.json"))
	var img := Image.create(W, H, false, Image.FORMAT_L8)
	img.fill(Color.BLACK)
	var n := 0
	for c in j.countries:
		for shape in c.get("shapes", []):
			var rings: Array = [shape.get("outer", [])]
			for h in shape.get("holes", []):
				rings.append(h)
			_fill(img, rings)
			n += 1
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets"))
	var err := img.save_png("res://assets/world_mask.png")
	print("build_world_mask: %d shapes, %s in %d ms" % [n, error_string(err), Time.get_ticks_msec() - t0])
	quit()


func _px(p) -> Vector2:
	return Vector2((float(p[0]) + 180.0) / 360.0 * W, (90.0 - float(p[1])) / 180.0 * H)


## Even-odd scanline fill of one shape (outer ring plus holes).
func _fill(img: Image, rings: Array) -> void:
	var edges := []
	var ymin := INF
	var ymax := -INF
	for ring in rings:
		var pts: Array = ring.map(_px)
		for i in pts.size():
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[(i + 1) % pts.size()]
			if a.y == b.y:
				continue
			edges.append([a, b])
			ymin = minf(ymin, minf(a.y, b.y))
			ymax = maxf(ymax, maxf(a.y, b.y))
	if edges.is_empty():
		return
	for y in range(maxi(0, int(floor(ymin))), mini(H, int(ceil(ymax)) + 1)):
		var sy := y + 0.5
		var xs := []
		for e in edges:
			var a: Vector2 = e[0]
			var b: Vector2 = e[1]
			if (sy >= a.y and sy < b.y) or (sy >= b.y and sy < a.y):
				xs.append(a.x + (sy - a.y) / (b.y - a.y) * (b.x - a.x))
		xs.sort()
		var i := 0
		while i + 1 < xs.size():
			for x in range(maxi(0, int(round(xs[i]))), mini(W, int(round(xs[i + 1])))):
				img.set_pixel(x, y, Color.WHITE)
			i += 2
