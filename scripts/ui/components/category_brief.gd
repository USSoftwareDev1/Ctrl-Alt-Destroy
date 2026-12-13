extends Control
## AI Lab category briefing (Phase 23, third pass): the left side of the
## research screen. Shows the category being viewed as a dossier: its large
## rendered artwork on a lit pedestal, what the category is for in plain
## words, how much of it is researched and what can be researched right now.
## Follows the research tree's category. Presentation only.

const DATA_PATH := "res://data/ui/research_categories.json"
const ICON := preload("res://scripts/ui/components/icon_view.gd")
const SURF := preload("res://scripts/ui/design/ui_surfaces.gd")
const T := preload("res://scripts/ui/design/ui_tokens.gd")

## The ResearchTree to follow.
var tree: Control

var _data := {}
var _shown := "-"
var _upgrades: Node
var _art: TextureRect
var _title: Label
var _blurb: Label
var _progress: Label
var _ready_label: Label
var _owned := 0
var _total := 0
var _accum := 0.0
var _t0 := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_upgrades = get_node_or_null(^"/root/Upgrades")
	var f := FileAccess.open(DATA_PATH, FileAccess.READ)
	var j = JSON.parse_string(f.get_as_text()) if f else null
	_data = j.get("categories", {}) if j is Dictionary else {}
	var cap := T.caption("◢ Research division", T.CYAN)
	cap.position = Vector2(22, 18)
	add_child(cap)
	_art = ICON.new()
	_art.name = "Art"
	add_child(_art)
	_title = T.label("", 24, T.TEXT_BRIGHT, "display_bold")
	_title.name = "Title"
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_title)
	_blurb = T.label("", 16, T.TEXT, "ui_medium")
	_blurb.name = "Blurb"
	_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_blurb)
	_progress = T.label("", 13, T.TEXT_DIM, "tech")
	_progress.name = "Progress"
	add_child(_progress)
	_ready_label = T.label("", 13, T.TEAL, "tech")
	_ready_label.name = "ReadyNow"
	add_child(_ready_label)
	resized.connect(_relayout)
	_t0 = Time.get_ticks_msec()
	_refresh()
	_relayout()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_accum += delta
	if _accum >= 0.25:
		_accum = 0.0
		_refresh()
	var ui := get_node_or_null(^"/root/UiSettings")
	if ui == null or not ui.reduced_motion():
		# the artwork floats gently above its pedestal
		var bob := sin((Time.get_ticks_msec() - _t0) / 1000.0 * 1.1) * 4.0
		_art.position.y = _art_y() + bob
		queue_redraw()


func _art_y() -> float:
	return 56.0


func _refresh() -> void:
	var cat: String = String(tree.category) if tree else ""
	if cat != _shown:
		_shown = cat
		var info: Dictionary = _data.get(cat, {})
		_title.text = cat.to_upper() if cat != "" else "ALL RESEARCH"
		_blurb.text = String(info.get("blurb", "Every research project available to the AI."))
		_art.texture = ICON.icon_for("upgrade", String(info.get("art", "neural_expansion")))
		_relayout()
	if _upgrades == null:
		return
	var owned := 0
	var total := 0
	var avail := 0
	for id in _upgrades.get_ids():
		var d = _upgrades.get_definition(id)
		if cat != "" and d.category != cat:
			continue
		total += 1
		if _upgrades.get_level(id) > 0:
			owned += 1
		elif tree and tree.get_node_for(id) and String(tree.get_node_for(id).state) == "available":
			avail += 1
	_owned = owned
	_total = total
	_progress.text = "RESEARCHED  %d / %d" % [owned, total]
	_ready_label.text = ("%d READY TO RESEARCH" % avail) if avail > 0 else "NOTHING AVAILABLE RIGHT NOW"
	_ready_label.add_theme_color_override(&"font_color", T.TEAL if avail > 0 else T.TEXT_MUTED)
	_art.tint = T.CYAN
	_art.glow = 0.35


func _relayout() -> void:
	var w := size.x
	var art := clampf(w - 120.0, 160.0, 250.0)
	_art.size = Vector2(art, art)
	_art.position = Vector2((w - art) / 2.0, _art_y())
	var y := _art_y() + art + 34.0
	_title.position = Vector2(22, y)
	_title.size = Vector2(w - 44, 0)
	y += _title.get_minimum_size().y + 8.0
	_blurb.position = Vector2(22, y)
	_blurb.size = Vector2(w - 44, 0)
	y += _blurb.get_minimum_size().y + 18.0
	_progress.position = Vector2(22, y)
	_ready_label.position = Vector2(22, y + 40)
	queue_redraw()


func _draw() -> void:
	var face := T.PANEL
	face.a = 0.88
	draw_style_box(SURF.plate(face, T.LINE, {"cut": T.CUT, "bevel": 0.7, "brackets": T.CYAN_DIM.lightened(0.2), "shadow": 0.5, "margin": 0}), Rect2(Vector2.ZERO, size))
	# lit pedestal under the artwork: concentric discs seen in perspective
	var art := _art.size.x
	var base := Vector2(size.x / 2.0, _art_y() + art + 8.0)
	for k in 4:
		var rx := art * (0.5 - k * 0.07)
		var ry := rx * 0.22
		var a := 0.10 + k * 0.05
		_ellipse(base, rx, ry, Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, a * 0.5), true)
	_ellipse(base, art * 0.5, art * 0.11, Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.55), false)
	# light cone rising from the pedestal
	var cone := PackedVector2Array([base + Vector2(-art * 0.42, 0), base + Vector2(art * 0.42, 0), base + Vector2(art * 0.25, -art * 0.95), base + Vector2(-art * 0.25, -art * 0.95)])
	draw_polygon(cone, PackedColorArray([Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.10), Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.10), Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.0), Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.0)]))
	# segmented progress bar
	var py := _progress.position.y + 22.0
	var segs := maxi(1, _total)
	var bw := size.x - 44.0
	var gap := 4.0
	var sw := (bw - gap * (segs - 1)) / segs
	for i in segs:
		var r := Rect2(Vector2(22 + i * (sw + gap), py), Vector2(sw, 8))
		draw_rect(r, T.TEAL if i < _owned else Color(T.LINE.r, T.LINE.g, T.LINE.b, 0.9))
		if i < _owned:
			draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), T.TEAL.lightened(0.4))
	# divider under the caption
	draw_line(Vector2(22, 40), Vector2(size.x - 22, 40), Color(T.LINE.r, T.LINE.g, T.LINE.b, 0.8), 1.0)


func _ellipse(c: Vector2, rx: float, ry: float, col: Color, filled: bool) -> void:
	var pts := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	if filled:
		draw_colored_polygon(pts, col)
	else:
		pts.append(pts[0])
		draw_polyline(pts, col, 1.5, true)
