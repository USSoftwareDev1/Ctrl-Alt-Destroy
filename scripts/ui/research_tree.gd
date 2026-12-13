extends Control
## The AI Lab's research tree: one hexagonal research node (research_node.gd)
## for every upgrade in the Upgrades global, in data-file order, with a
## connection line from each node to each of its prerequisites.
##
## UI only and generic: it never names an upgrade. Nodes are created when the
## game starts and rebuilt whenever the upgrade data is (re)loaded, so adding
## an entry to data/upgrades/upgrades.json adds a node. Each node is named
## after its upgrade id.
##
## Clicking a node selects it (selected_id, selection_changed); the right-hand
## panel (upgrade_details_panel.gd) shows the selected upgrade.
##
## Connection lines run between the edges of the two hexagons (never across
## them) and are drawn behind the nodes: green (met_color) once the
## prerequisite is owned, grey (unmet_color) while it isn't. They update
## whenever an upgrade is bought, researched, devolved or a new game starts.
## Prerequisites naming an upgrade with no node are skipped. Lines to the
## alternatives of an "any one of" prerequisite are dashed, the node gets an
## "ANY ONE REQUIRED" caption, and mutually exclusive nodes in the same row get
## a "MUTUALLY EXCLUSIVE" caption under them.
##
## Zoom and pan: the nodes and lines sit on a canvas inside this control,
## which clips it. The mouse wheel zooms in and out toward the pointer, between
## min_zoom and max_zoom, also while over a node. Click-and-drag on empty space
## pans; a press only becomes a drag once the mouse moves more than
## drag_threshold pixels. The view can't be panned so far that the tree leaves
## the screen (at least pan_margin pixels of it stay visible). A tree is first
## shown fitted to the screen (fit_view: zoomed out if it's too big, never in
## past 1, centred), and refits when the window is resized until the player
## zooms or pans; reset_view() returns to that fitted view. Zoom and pan are
## display only and never affect the simulation.
##
## Categories: the tree shows one category at a time (set_category, chosen by
## the category tabs, research_category_tabs.gd); "" shows every upgrade. Each
## category is a separate tree with its own zoom and pan, remembered while you
## switch tabs. Prerequisites in another category get no line (the tooltip and
## panel still list them). Switching clears the selection if the selected
## upgrade isn't in the new category.
##
## Layout by tier (every tree uses it): each tier from the data is a row,
## lowest tier at the top, highest at the bottom, labelled "TIER n" on the
## left. Within a row each node is placed under the average position of its
## prerequisites from earlier rows (so a node needing two upgrades sits
## between them and lines don't cross); nodes are kept at least column_gap
## apart and each group stays centred on where it wants to be. Nodes with no
## prerequisites in an earlier row keep data order. Tiers with no upgrades
## leave no empty row.

const RESEARCH_NODE := preload("res://scripts/ui/research_node.gd")

## Hexagon radius of each node, in pixels.
@export var node_radius: float = 88.0
@export_group("Tier layout")
## Horizontal space between nodes in the same tier, in pixels.
@export var column_gap: float = 28.0
## Vertical space between tiers, in pixels (room for the connection lines).
@export var row_gap: float = 26.0
## Width kept on the left for the "TIER n" labels, in pixels.
@export var tier_label_width: float = 90.0
## Tier label text (%d = tier).
@export var tier_label_format: String = "TIER %d"
@export var tier_label_color := Color(0.42, 0.52, 0.58)
@export var tier_label_font_size: int = 14
@export_group("Zoom and pan")
## Smallest zoom (zoomed out).
@export_range(0.1, 1.0, 0.05) var min_zoom: float = 0.4
## Largest zoom (zoomed in).
@export_range(1.0, 5.0, 0.1) var max_zoom: float = 2.0
## Zoom multiplier for one mouse-wheel notch.
@export_range(1.01, 2.0, 0.01) var zoom_step: float = 1.15
## Distance in pixels the mouse must move while held before a click becomes a drag.
@export_range(0.0, 32.0, 1.0) var drag_threshold: float = 4.0
## Pixels of the tree that always stay on screen when panning.
@export var pan_margin: float = 80.0
## Space kept around the tree when it is fitted to the screen, in pixels.
@export var fit_margin: float = 8.0
@export_group("Connections")
## Width of the connection lines, in pixels.
@export var line_width: float = 3.0
## Line colour once the prerequisite is owned.
@export var met_color := Color(0.16, 0.76, 0.66)
## Line colour while the prerequisite isn't owned yet.
@export var unmet_color := Color(0.16, 0.25, 0.29)
## Dash length of lines to "any one of" prerequisites, in pixels.
@export var dash_length: float = 9.0
## Caption above a node that needs any one of several prerequisites.
@export var any_caption: String = "ANY ONE REQUIRED"
## Caption under a row's mutually exclusive nodes.
@export var exclusive_caption: String = "MUTUALLY EXCLUSIVE"
@export var caption_color := Color(1.0, 0.71, 0.28)
@export var caption_font_size: int = 12
## Distance between a caption and its node(s), in pixels.
@export var caption_gap: float = 10.0
@export_group("")

## Emitted when the selected node changes ("" = nothing selected).
signal selection_changed(upgrade_id: String)
## Emitted when the zoom level changes.
signal zoom_changed(zoom: float)

## Id of the selected node's upgrade ("" = nothing selected). Clicking a node
## selects it; the selection survives a new game, and is cleared if the data
## is reloaded without that upgrade.
var selected_id: String = ""
## Current zoom (1 = normal size).
var zoom: float = 1.0
## Category shown ("" = every upgrade).
var category: String = ""
## The canvas holding the nodes and lines; scaled by zoom, moved by panning.
var canvas: Control

var _upgrades: Node
var _pan := Vector2()          # canvas top-left in this control's coordinates
var _views := {}               # category -> [zoom, pan] remembered between tabs
var _tier_rows := []           # [[tier, centre y], ...] for the tier labels
var _auto_fit := true          # still on the fitted view (no zoom or pan by the player)
var _pressing := false
var _dragging := false
var _press_pos := Vector2()
var _pan_at_press := Vector2()


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	canvas = Control.new()
	canvas.name = "Canvas"
	# PASS: wheel events over a node bubble up to this control (zoom works there too)
	canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	canvas.draw.connect(_draw_connections)
	add_child(canvas)
	_upgrades = get_node_or_null(^"/root/Upgrades")
	if _upgrades == null:
		push_warning("ResearchTree: Upgrades not found")
		return
	_upgrades.upgrades_loaded.connect(func(_n): rebuild())
	_upgrades.level_gained.connect(func(_id, _l, _r): canvas.queue_redraw())
	_upgrades.level_lost.connect(func(_id, _l, _r): canvas.queue_redraw())
	_upgrades.owned_reset.connect(canvas.queue_redraw)
	resized.connect(_on_resized)
	rebuild()
	fit_view()


# The window changed size: refit unless the player has zoomed or panned.
func _on_resized() -> void:
	_layout()
	if _auto_fit:
		fit_view()


## Replaces every node with one per loaded upgrade.
func rebuild() -> void:
	for c in canvas.get_children():
		canvas.remove_child(c)
		c.queue_free()
	if _upgrades == null:
		return
	for id in _upgrades.get_ids():
		if category != "" and _upgrades.get_definition(id).category != category:
			continue
		var n: BaseButton = RESEARCH_NODE.new()
		n.name = id
		n.upgrade_id = id
		n.radius = node_radius
		n.clicked.connect(select)
		n.double_clicked.connect(_buy_from_double_click)
		canvas.add_child(n)
	_layout()
	if selected_id != "" and get_node_for(selected_id) == null:
		select("")
	else:
		_mark_selected()


## Shows only upgrades of this category ("" = all), as a separate tree:
## remembers the current zoom and pan for the old category and restores the
## new category's (zoom 1, top-left the first time).
func set_category(c: String) -> void:
	if c == category and canvas.get_child_count() > 0:
		return
	_views[category] = [zoom, _pan, _auto_fit]
	category = c
	var was := zoom
	if _views.has(c):
		var v: Array = _views[c]
		zoom = v[0]
		_pan = v[1]
		_auto_fit = v[2]
		rebuild()
	else:
		rebuild()
		fit_view()   # first time this tree is shown: fit it to the screen
	if not is_equal_approx(was, zoom):
		zoom_changed.emit(zoom)


## Selects the node for this upgrade id ("" clears the selection).
func select(id: String) -> void:
	if id != "" and get_node_for(id) == null:
		return
	var changed := id != selected_id
	selected_id = id
	_mark_selected()
	if changed:
		selection_changed.emit(id)


func _mark_selected() -> void:
	for n in get_nodes():
		n.selected = n.upgrade_id == selected_id


## The node for an upgrade id, or null.
func get_node_for(id: String) -> BaseButton:
	return canvas.get_node_or_null(NodePath(id)) as BaseButton if canvas else null


## Every research node, in data order.
func get_nodes() -> Array:
	return canvas.get_children() if canvas else []


## Every connection line: [prerequisite id, upgrade id, met (prerequisite
## owned), start point, end point, alternative (part of an "any one of" entry)] (points in canvas coordinates, i.e. before
## zoom and pan), in data order.
func get_connections() -> Array:
	var out := []
	if _upgrades == null:
		return out
	for n in get_nodes():
		var d = _upgrades.get_definition(n.upgrade_id)
		if d == null:
			continue
		for entry in d.prerequisites:
			var opts: PackedStringArray = _upgrades.prerequisite_options(entry)
			for p in opts:
				var pn := get_node_for(p)
				if pn == null:
					continue
				var ends := _edge_points(pn, n)
				out.append([p, n.upgrade_id, _upgrades.get_level(p) > 0, ends[0], ends[1], opts.size() > 1])
	return out


func _draw_connections() -> void:
	var font := get_theme_font(&"font", &"Label")
	for row in _tier_rows:
		var y: float = row[1] + font.get_ascent(tier_label_font_size) / 2.0
		canvas.draw_string(font, Vector2(0, y), tier_label_format % row[0], HORIZONTAL_ALIGNMENT_LEFT, tier_label_width, tier_label_font_size, tier_label_color)
		canvas.draw_line(Vector2(0, y + 8), Vector2(tier_label_width * 0.55, y + 8), Color(tier_label_color.r, tier_label_color.g, tier_label_color.b, 0.6), 1.0)
	var t := Time.get_ticks_msec() / 1000.0
	var moving := not _reduced_motion()
	for c in get_connections():
		var col: Color = met_color if c[2] else unmet_color
		# conduits: a dark channel, a glow when powered, a bright core
		canvas.draw_line(c[3], c[4], Color(0, 0, 0, 0.55), line_width + 4.0, true)
		if c[2]:
			canvas.draw_line(c[3], c[4], Color(col.r, col.g, col.b, 0.18), line_width + 7.0, true)
		if c[5]:
			canvas.draw_dashed_line(c[3], c[4], col, line_width, dash_length, true, true)
		else:
			canvas.draw_line(c[3], c[4], col, line_width, true)
			canvas.draw_line(c[3], c[4], Color(1, 1, 1, 0.22 if c[2] else 0.05), 1.0, true)
		# data pulses travel down powered conduits
		if c[2] and moving:
			var len: float = (c[4] - c[3]).length()
			var n := maxi(1, int(len / 90.0))
			for k in n:
				var f := fmod(t * 0.45 + float(k) / n + float(hash(c[1]) % 97) / 97.0, 1.0)
				var q: Vector2 = (c[3] as Vector2).lerp(c[4], f)
				canvas.draw_circle(q, 4.5, Color(col.r, col.g, col.b, 0.25))
				canvas.draw_circle(q, 2.2, col.lightened(0.5))
	for cap in get_captions():
		var w := font.get_string_size(cap[0], HORIZONTAL_ALIGNMENT_LEFT, -1, caption_font_size).x
		canvas.draw_string(font, cap[1] - Vector2(w / 2.0, 0), cap[0], HORIZONTAL_ALIGNMENT_LEFT, -1, caption_font_size, caption_color)


## Relationship captions drawn on the tree: [[text, baseline centre], ...].
## "ANY ONE REQUIRED" above each node with an "any one of" prerequisite;
## "MUTUALLY EXCLUSIVE" under each row's group of mutually exclusive nodes.
func get_captions() -> Array:
	var out := []
	if _upgrades == null:
		return out
	var nodes := get_nodes()
	for n in nodes:
		var d = _upgrades.get_definition(n.upgrade_id)
		if d and Array(d.prerequisites).any(func(e): return _upgrades.prerequisite_options(e).size() > 1):
			out.append([any_caption, Vector2(n.position.x + n.size.x / 2.0, n.position.y - caption_gap)])
	var done := {}
	for n in nodes:
		if done.has(n):
			continue
		var group := [n]
		for m in nodes:
			if m != n and m.position.y == n.position.y and _upgrades.are_exclusive(n.upgrade_id, m.upgrade_id):
				group.append(m)
		if group.size() < 2:
			continue
		var x := 0.0
		for g in group:
			done[g] = true
			x += g.position.x + g.size.x / 2.0
		out.append([exclusive_caption, Vector2(x / group.size(), n.position.y + n.size.y + caption_gap + caption_font_size)])
	return out


## The area the nodes cover, in canvas coordinates.
func get_content_rect() -> Rect2:
	var r := Rect2()
	var first := true
	for n in get_nodes():
		var nr := Rect2(n.position, n.size)
		r = nr if first else r.merge(nr)
		first = false
	if not first:
		r = r.merge(Rect2(Vector2(0, r.position.y), Vector2(1, 1)))   # the tier labels' column
	return r


# ---- Zoom and pan --------------------------------------------------------

## Top-left of the canvas in this control's coordinates (the pan).
func get_pan() -> Vector2:
	return _pan


## Sets the zoom, keeping the canvas point under `anchor` (this control's
## coordinates) fixed on screen. Clamped to min_zoom..max_zoom.
func zoom_at(anchor: Vector2, new_zoom: float) -> void:
	new_zoom = clampf(new_zoom, min_zoom, max_zoom)
	if is_equal_approx(new_zoom, zoom):
		return
	var point := (anchor - _pan) / zoom
	_auto_fit = false
	zoom = new_zoom
	_pan = anchor - point * zoom
	_apply_view()
	zoom_changed.emit(zoom)


## Moves the view by `delta` pixels (clamped so the tree stays on screen).
func pan_by(delta: Vector2) -> void:
	_auto_fit = false
	_pan += delta
	_apply_view()


## Back to the starting view: the whole tree fits on screen (zoom at most 1,
## at least min_zoom), centred horizontally, top-aligned.
func reset_view() -> void:
	fit_view()


## Zooms and pans so the whole tree fits inside this control (never zooming
## in past 1), centred horizontally with fit_margin pixels at the top.
func fit_view() -> void:
	var was := zoom
	var c := get_content_rect()
	var avail := size - Vector2(fit_margin, fit_margin) * 2.0
	if c.size.x <= 0.0 or c.size.y <= 0.0 or avail.x <= 0.0 or avail.y <= 0.0:
		zoom = 1.0
		_pan = Vector2.ZERO
	else:
		zoom = clampf(minf(1.0, minf(avail.x / c.size.x, avail.y / c.size.y)), min_zoom, 1.0)
		_pan = Vector2((size.x - c.size.x * zoom) / 2.0, fit_margin) - c.position * zoom
	_auto_fit = true
	_apply_view()
	if not is_equal_approx(was, zoom):
		zoom_changed.emit(zoom)


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb:
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_at(mb.position, zoom * zoom_step)
			accept_event()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_at(mb.position, zoom / zoom_step)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_pressing = mb.pressed
			if mb.pressed:
				_press_pos = mb.position
				_pan_at_press = _pan
			else:
				_dragging = false
			accept_event()
		return
	var mm := event as InputEventMouseMotion
	if mm and _pressing:
		if not _dragging and mm.position.distance_to(_press_pos) > drag_threshold:
			_dragging = true
		if _dragging:
			_auto_fit = false
			_pan = _pan_at_press + (mm.position - _press_pos)
			_apply_view()
		accept_event()


func _apply_view() -> void:
	if canvas == null:
		return
	# keep at least pan_margin pixels of the tree inside the view
	var c := get_content_rect()
	var lo := Vector2(pan_margin, pan_margin) - c.end * zoom
	var hi := size - Vector2(pan_margin, pan_margin) - c.position * zoom
	_pan = Vector2(clampf(_pan.x, lo.x, maxf(lo.x, hi.x)), clampf(_pan.y, lo.y, maxf(lo.y, hi.y)))
	canvas.scale = Vector2(zoom, zoom)
	canvas.position = _pan


# The points where the line between two nodes' centres leaves each hexagon.
func _edge_points(a: Control, b: Control) -> Array:
	var ca: Vector2 = a.position + a.size / 2.0
	var cb: Vector2 = b.position + b.size / 2.0
	return [_exit_point(a, ca, cb), _exit_point(b, cb, ca)]


func _exit_point(n: Control, from: Vector2, to: Vector2) -> Vector2:
	var corners: PackedVector2Array = n.get_corners()
	for i in corners.size():
		var p1: Vector2 = n.position + corners[i]
		var p2: Vector2 = n.position + corners[(i + 1) % corners.size()]
		var hit = Geometry2D.segment_intersects_segment(from, to, p1, p2)
		if hit != null:
			return hit
	return from


## Rows of the current layout: [[tier, centre y], ...], top to bottom.
func get_tier_rows() -> Array:
	return _tier_rows.duplicate(true)


func _layout() -> void:
	var hex := RESEARCH_NODE.hex_size(node_radius)
	var step := hex.x + column_gap
	var row_h := hex.y + row_gap
	# group nodes by tier, keeping data order inside a tier
	var by_tier := {}
	var data_index := {}
	var i := 0
	for n in get_nodes():
		var d = _upgrades.get_definition(n.upgrade_id) if _upgrades else null
		var t: int = d.tier if d else 1
		if not by_tier.has(t):
			by_tier[t] = []
		by_tier[t].append(n)
		data_index[n] = i
		i += 1
	var tiers: Array = by_tier.keys()
	tiers.sort()
	var x_of := {}   # upgrade id -> centre x (from rows already placed)
	_tier_rows.clear()
	for r in tiers.size():
		var row: Array = by_tier[tiers[r]]
		# where each node wants to be: under the average of its placed prerequisites
		var wants := []
		var rightmost := -INF
		for n in row:
			var xs := []
			var d = _upgrades.get_definition(n.upgrade_id)
			for entry in d.prerequisites:
				for p in _upgrades.prerequisite_options(entry):
					if x_of.has(p):
						xs.append(x_of[p])
			if not xs.is_empty():
				var want: float = xs.reduce(func(a, b): return a + b) / xs.size()
				wants.append([n, want])
				rightmost = maxf(rightmost, want)
		# nodes with no placed prerequisite follow, in data order
		var next := 0.0 if rightmost == -INF else rightmost + step
		for n in row:
			if not wants.any(func(w): return w[0] == n):
				wants.append([n, next])
				next += step
		wants.sort_custom(func(a, b): return a[1] < b[1] or (a[1] == b[1] and data_index[a[0]] < data_index[b[0]]))
		# keep nodes step apart, then centre the row on where it wanted to be
		var placed := []
		for w in wants:
			placed.append(w[1] if placed.is_empty() else maxf(w[1], placed[-1] + step))
		var shift: float = (wants.reduce(func(a, w): return a + w[1], 0.0) - placed.reduce(func(a, x): return a + x, 0.0)) / wants.size()
		for k in wants.size():
			x_of[wants[k][0].upgrade_id] = placed[k] + shift
		_tier_rows.append([tiers[r], r * row_h + hex.y / 2.0])
	# move everything right of the tier labels
	var min_x := INF
	for id in x_of:
		min_x = minf(min_x, x_of[id])
	var offset := tier_label_width + hex.x / 2.0 - (min_x if min_x != INF else 0.0)
	for n in get_nodes():
		var t: int = _upgrades.get_definition(n.upgrade_id).tier
		n.size = hex
		n.position = Vector2(x_of[n.upgrade_id] + offset - hex.x / 2.0, tiers.find(t) * row_h)
	canvas.size = get_content_rect().end
	canvas.queue_redraw()
	_apply_view()


# ---- Phase 23 third pass: animated conduits ---------------------------------------

var _anim_accum := 0.0


func _reduced_motion() -> bool:
	var ui := get_node_or_null(^"/root/UiSettings")
	return ui != null and ui.reduced_motion()


func _process(delta: float) -> void:
	if canvas == null or not is_visible_in_tree() or _reduced_motion():
		return
	_anim_accum += delta
	if _anim_accum >= 1.0 / 30.0:
		_anim_accum = 0.0
		canvas.queue_redraw()


## Double-clicking a research node selects and buys it, exactly like the Buy
## button (Upgrades.purchase checks every rule; a refusal plays the reject sound).
func _buy_from_double_click(id: String) -> void:
	select(id)
	if _upgrades and _upgrades.get_level(id) == 0 and not _upgrades.is_researching(id):
		_upgrades.purchase(id)
