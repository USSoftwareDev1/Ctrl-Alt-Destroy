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
## Prerequisites naming an upgrade with no node are skipped.
##
## Zoom and pan: the nodes and lines sit on a canvas inside this control,
## which clips it. The mouse wheel zooms in and out toward the pointer, between
## min_zoom and max_zoom, also while over a node. Click-and-drag on empty space
## pans; a press only becomes a drag once the mouse moves more than
## drag_threshold pixels. The view can't be panned so far that the tree leaves
## the screen (at least pan_margin pixels of it stay visible). reset_view()
## returns to zoom 1 at the top-left. Zoom and pan are display only and never
## affect the simulation.
##
## Categories: the tree shows one category at a time (set_category, chosen by
## the category tabs, research_category_tabs.gd); "" shows every upgrade. Each
## category is a separate tree with its own zoom and pan, remembered while you
## switch tabs. Prerequisites in another category get no line (the tooltip and
## panel still list them). Switching clears the selection if the selected
## upgrade isn't in the new category.
##
## Layout (for now): a honeycomb row of flat-topped hexagons from the top-left,
## every other node shifted down half a hexagon, wrapping onto a new row when
## the screen is full. Arranging by tier or category is for a later step.

const RESEARCH_NODE := preload("res://scripts/ui/research_node.gd")

## Hexagon radius of each node, in pixels.
@export var node_radius: float = 78.0
## Space between neighbouring hexagons, in pixels (room for the connection lines).
@export var gap: float = 40.0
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
@export_group("Connections")
## Width of the connection lines, in pixels.
@export var line_width: float = 3.0
## Line colour once the prerequisite is owned.
@export var met_color := Color("4ade80")
## Line colour while the prerequisite isn't owned yet.
@export var unmet_color := Color("5b5f66")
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
	resized.connect(_layout)
	rebuild()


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
	_views[category] = [zoom, _pan]
	category = c
	var v: Array = _views.get(c, [1.0, Vector2.ZERO])
	var was := zoom
	zoom = v[0]
	_pan = v[1]
	rebuild()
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
## owned), start point, end point] (points in canvas coordinates, i.e. before
## zoom and pan), in data order.
func get_connections() -> Array:
	var out := []
	if _upgrades == null:
		return out
	for n in get_nodes():
		var d = _upgrades.get_definition(n.upgrade_id)
		if d == null:
			continue
		for p in d.prerequisites:
			var pn := get_node_for(p)
			if pn == null:
				continue
			var ends := _edge_points(pn, n)
			out.append([p, n.upgrade_id, _upgrades.get_level(p) > 0, ends[0], ends[1]])
	return out


func _draw_connections() -> void:
	for c in get_connections():
		canvas.draw_line(c[3], c[4], met_color if c[2] else unmet_color, line_width, true)


## The area the nodes cover, in canvas coordinates.
func get_content_rect() -> Rect2:
	var r := Rect2()
	var first := true
	for n in get_nodes():
		var nr := Rect2(n.position, n.size)
		r = nr if first else r.merge(nr)
		first = false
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
	zoom = new_zoom
	_pan = anchor - point * zoom
	_apply_view()
	zoom_changed.emit(zoom)


## Moves the view by `delta` pixels (clamped so the tree stays on screen).
func pan_by(delta: Vector2) -> void:
	_pan += delta
	_apply_view()


## Back to zoom 1 with the tree at the top-left.
func reset_view() -> void:
	var was := zoom
	zoom = 1.0
	_pan = Vector2.ZERO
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


func _layout() -> void:
	var hex := RESEARCH_NODE.hex_size(node_radius)
	var step_x := 1.5 * node_radius + gap
	var row_h := hex.y * 1.5 + gap
	var per_row := maxi(1, int(floor((size.x - hex.x) / step_x)) + 1)
	var i := 0
	for n in get_nodes():
		var col := i % per_row
		var row := i / per_row
		n.size = hex
		n.position = Vector2(col * step_x, row * row_h + (hex.y / 2.0 + gap / 2.0 if col % 2 == 1 else 0.0))
		i += 1
	canvas.size = get_content_rect().end
	canvas.queue_redraw()
	_apply_view()
