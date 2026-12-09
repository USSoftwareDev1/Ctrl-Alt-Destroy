extends Control
## Draws the flat vector world map on the World screen, one selectable region
## per gameplay region (groups of countries, see data/world/regions.json).
##
## Display and input only. Borders, countries and regions come from
## WorldMapData; colours and line widths come from the "WorldMap" entries in
## the shared theme. The map uses a flat (equirectangular) projection and keeps
## its proportions, centred. Only region borders are drawn: borders between
## countries in the same region are hidden.
##
## Every region is individually selectable: hovering highlights it and shows a
## tooltip with its name, id and member countries; clicking selects it (click
## the sea to clear). The selection is announced with region_selected.
##
## Mouse wheel zooms in and out toward the mouse pointer, between min_zoom and
## max_zoom. Click-and-drag pans the zoomed map: a press only becomes a drag
## once the mouse moves more than drag_threshold pixels, so a plain click still
## selects. The map always covers its frame: it never pulls away from an edge.
##
## Countries are coloured by the current overlay: one attribute from the
## simulation with its own colour scale (Stability by default: green at 100,
## through amber, to dark red at 0). Overlays are listed in
## config/map_coloring_config.tres and switched with set_overlay() (the overlay
## selector on the World screen). Colours are read from WorldState; the map
## never changes the simulation.
##
## Layers: a clipping canvas the size of the map frame holds a content layer
## the size of the zoomed map. The content is redrawn only when the size or
## zoom changes, or when a country's colour actually changes; panning just
## moves it. Hover and selection are drawn on a separate overlay so they update
## instantly.

## Emitted when the selected region changes. id is "" when nothing is selected.
signal region_selected(id: String)
## Emitted when the region under the mouse changes. id is "" over the sea.
signal hovered_region_changed(id: String)
## Emitted when the zoom level changes.
signal zoom_changed(zoom: float)
## Emitted when the map is panned.
signal view_moved()
## Emitted when the colour overlay changes (index into coloring.overlays).
signal overlay_changed(index: int)

## Country border data file.
@export_file("*.json") var data_path: String = "res://data/world/countries.json"
## Region grouping file.
@export_file("*.json") var regions_path: String = "res://data/world/regions.json"
## Map country info file (names, geographic regions, continents).
@export_file("*.json") var info_path: String = "res://data/world/country_info.json"
## Westmost and eastmost longitude shown, in degrees.
@export var lon_range := Vector2(-180.0, 180.0)
## Southmost and northmost latitude shown, in degrees (Antarctica is not a country and is left off).
@export var lat_range := Vector2(-58.0, 84.0)
## Spacing of the faint grid lines, in degrees. 0 hides the grid.
@export_range(0.0, 90.0, 5.0) var grid_step: float = 30.0
@export_group("Zoom")
## Smallest zoom (1 = whole map fits).
@export_range(1.0, 4.0, 0.1) var min_zoom: float = 1.0
## Largest zoom.
@export_range(1.0, 32.0, 0.5) var max_zoom: float = 8.0
## Zoom multiplier for one mouse-wheel notch.
@export_range(1.01, 2.0, 0.01) var zoom_step: float = 1.2
@export_group("Panning")
## Distance in pixels the mouse must move while held before a click becomes a drag.
@export_range(0.0, 32.0, 1.0) var drag_threshold: float = 4.0
@export_group("Colouring")
## Colouring settings (attribute and colour scale).
@export var coloring: Resource = preload("res://config/map_coloring_config.tres")
@export_group("Influence pulse")
## Play a pulse on a country the first time AI influence appears there.
@export var pulse_enabled: bool = true
## How long one pulse lasts, in real seconds (it's only an animation).
@export_range(0.1, 10.0, 0.1) var pulse_duration: float = 1.6
## Colour of the pulse (magenta, like the AI influence overlay).
@export var pulse_color: Color = Color(0.85, 0.45, 0.95, 1.0)
## How far the expanding ring grows beyond the country's size, in pixels.
@export_range(0.0, 400.0, 1.0) var pulse_ring_growth: float = 60.0

## Id of the selected region, or "".
var selected_region_id: String = ""
## Id of the region under the mouse, or "".
var hovered_region_id: String = ""
## Current zoom level (min_zoom = whole map).
var zoom: float = 1.0
## Index of the colour overlay shown (into coloring.overlays).
var current_overlay: int = 0

var _data
var _map_rect := Rect2()       # map frame in this control's coordinates (zoom 1 fits exactly)
var _view_offset := Vector2()  # top-left of the zoomed map relative to the frame (always <= 0)
var _fills := {}       # region id -> Array[PackedVector2Array]: member country shapes, content coords
var _outlines := {}    # region id -> Array[PackedVector2Array]: merged region borders, content coords
var _draw_order: Array = []   # region dicts, largest first
var _canvas: Control   # clipping frame
var _content: Control  # zoomed map, moved by panning
var _overlay: Control  # hover + selection, inside _content
var _pressing := false
var _dragging := false
var _press_pos := Vector2()
var _world: Node                # WorldState autoload (read only)
var _colors := {}               # region id -> current fill colour
var _sector_overlays := []      # one MapOverlay per sector (built from the sector list)
const MAP_OVERLAY := preload("res://scripts/ui/map_overlay.gd")
## Number of times the base map has been redrawn (for diagnostics/tests).
var redraw_count := 0
var _pulse_layer: Control       # first-influence pulses, inside _content
var _pulses := {}               # region id -> pulse start time (msec)
var _influenced := {}           # region ids that have had AI influence this game


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	zoom = clampf(zoom, min_zoom, max_zoom)
	_data = load("res://scripts/world/world_map_data.gd").load_from(data_path, regions_path, info_path)
	if _data:
		_draw_order = _data.regions.duplicate()
		_draw_order.sort_custom(func(a, b): return a.bbox.get_area() > b.bbox.get_area())
	_canvas = _make_layer("MapCanvas", self)
	_canvas.clip_contents = true
	_content = _make_layer("MapContent", _canvas)
	_content.draw.connect(_draw_map)
	_overlay = _make_layer("SelectionOverlay", _content)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.draw.connect(_draw_overlay)
	_pulse_layer = _make_layer("PulseLayer", _content)
	_pulse_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pulse_layer.draw.connect(_draw_pulses)
	resized.connect(_on_resized)
	mouse_exited.connect(func(): _set_hovered(""))
	_world = get_node_or_null(^"/root/WorldState")
	if _world:
		_world.country_changed.connect(func(_id, _a, _v): _update_colors())
		_world.country_changed.connect(_on_country_changed)
		_world.world_reset.connect(_update_colors)
		_world.sector_changed.connect(func(_id, _s, _h): _update_colors())
		_world.world_reset.connect(_remember_influenced)
		_remember_influenced()
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): _update_colors())
	_build_sector_overlays()
	if coloring and not coloring.overlays.is_empty():
		current_overlay = clampi(coloring.default_overlay, 0, coloring.overlays.size() - 1)
	_compute_colors()
	_on_resized()


## Fill colour of a map country, from the current overlay (or the plain
## land colour if colouring is off or the country has no state).
func get_region_color(id: String) -> Color:
	return _colors.get(id, get_theme_color(&"land", &"WorldMap"))


## The current overlay resource (display_name, attribute or sector,
## gradient), or null.
func get_overlay() -> Resource:
	var all := _all_overlays()
	if all.is_empty():
		return null
	return all[clampi(current_overlay, 0, all.size() - 1)]


## The overlay at `index` (attribute overlays from the config first, then one
## per sector), or null.
func get_overlay_at(index: int) -> Resource:
	var all := _all_overlays()
	return all[index] if index >= 0 and index < all.size() else null


## Number of overlays available (attribute overlays + sector overlays).
func get_overlay_count() -> int:
	return _all_overlays().size()


## Index of the overlay for one sector's Health (-1 if none).
func get_sector_overlay_index(sector_id: StringName) -> int:
	var all := _all_overlays()
	for i in all.size():
		if all[i].sector == sector_id and sector_id != &"":
			return i
	return -1


func _all_overlays() -> Array:
	if coloring == null:
		return []
	return coloring.overlays + _sector_overlays


# One overlay per sector in the sector list, sharing the config's sector
# gradient (see map_coloring_config.gd).
func _build_sector_overlays() -> void:
	_sector_overlays.clear()
	if coloring == null or not coloring.sector_overlays or _world == null:
		return
	for sector in _world.get_sector_list():
		var o: Resource = MAP_OVERLAY.new()
		o.display_name = sector.name
		o.sector = sector.id
		o.gradient = coloring.sector_gradient
		o.description = coloring.sector_description % sector.name if coloring.sector_description.contains("%s") else coloring.sector_description
		_sector_overlays.append(o)


## Switches the map to overlay `index` (out-of-range indexes are ignored).
func set_overlay(index: int) -> void:
	if index < 0 or index >= get_overlay_count() or index == current_overlay:
		return
	current_overlay = index
	_update_colors()
	_overlay.queue_redraw()
	overlay_changed.emit(index)


## Colour the current overlay's scale gives for a value from 0 to 100.
func color_for_value(value: float) -> Color:
	var o := get_overlay()
	if o == null or o.gradient == null:
		return get_theme_color(&"land", &"WorldMap")
	return o.gradient.sample(clampf(value, 0.0, 100.0) / 100.0)


func _compute_colors() -> bool:
	var changed := false
	if _data == null:
		return false
	var land := get_theme_color(&"land", &"WorldMap")
	var o := get_overlay()
	for r in _data.regions:
		var c := land
		if coloring and coloring.enabled and o and o.gradient and _world:
			var s = _world.get_country(r.id)
			if s:
				if o.sector != &"":
					var sec = s.get_sector(o.sector)
					c = color_for_value(sec.health) if sec else land
				elif s.is_attribute(o.attribute):
					c = color_for_value(s.get_value(o.attribute))
				else:
					c = color_for_value(float(s.get(o.attribute)))   # a country value that isn't one of the 14 attributes, e.g. crisis_pressure
		if _colors.get(r.id) != c:
			_colors[r.id] = c
			changed = true
	return changed


# Recolours only if some country's colour actually changed.
func _update_colors() -> void:
	if _compute_colors():
		_content.queue_redraw()


func _make_layer(layer_name: String, parent: Node) -> Control:
	var c := Control.new()
	c.name = layer_name
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


## The loaded map data (WorldMapData), or null if it failed to load.
func get_data():
	return _data


## Selects a region by id ("" clears the selection). Unknown ids are ignored.
func select_region(id: String) -> void:
	if id != "" and (_data == null or not _data.has_region(id)):
		return
	if id == selected_region_id:
		return
	selected_region_id = id
	_overlay.queue_redraw()
	region_selected.emit(id)


## Sets the zoom, keeping the map point under `anchor` (control coordinates)
## fixed on screen. The zoom is clamped to min_zoom..max_zoom.
func zoom_at(anchor: Vector2, new_zoom: float) -> void:
	new_zoom = clampf(new_zoom, min_zoom, max_zoom)
	if is_equal_approx(new_zoom, zoom):
		return
	var lon_lat := unproject(anchor)
	zoom = new_zoom
	_view_offset = (anchor - _map_rect.position) - _uv(lon_lat) * _map_rect.size * zoom
	_apply_view(true)
	zoom_changed.emit(zoom)


## Returns to the whole-map view.
func reset_zoom() -> void:
	zoom_at(_map_rect.get_center(), min_zoom)


## Resets both zoom and position to the starting view (whole map at min_zoom,
## top-left aligned). Emits zoom_changed and/or view_moved if anything changed.
func reset_view() -> void:
	var zoom_was := zoom
	var offset_was := _view_offset
	zoom = min_zoom
	_view_offset = Vector2.ZERO
	_apply_view(not is_equal_approx(zoom_was, zoom))
	if not is_equal_approx(zoom_was, zoom):
		zoom_changed.emit(zoom)
	if _view_offset != offset_was:
		view_moved.emit()
	if not _dragging:
		_set_hovered(region_at_point(get_local_mouse_position()))


## True when the map is at its starting zoom and position.
func is_default_view() -> bool:
	return is_equal_approx(zoom, min_zoom) and _view_offset.is_zero_approx()


## Moves the zoomed map by `delta` pixels (positive x moves the map right).
## Stops at the edges. Returns the distance actually moved.
func pan_by(delta: Vector2) -> Vector2:
	var before := _view_offset
	_view_offset += delta
	_apply_view(false)
	var moved := _view_offset - before
	if moved != Vector2.ZERO:
		view_moved.emit()
	return moved


## True while the map is being dragged.
func is_dragging() -> bool:
	return _dragging


## Rectangle (in this control's coordinates) of the map frame.
func get_map_rect() -> Rect2:
	return _map_rect


## Rectangle (in this control's coordinates) the whole, possibly zoomed, map covers.
func get_view_rect() -> Rect2:
	return Rect2(_map_rect.position + _view_offset, _map_rect.size * zoom)


## Converts longitude/latitude (degrees) to a point inside this control.
func project(lon_lat: Vector2) -> Vector2:
	return _map_rect.position + _view_offset + _uv(lon_lat) * _map_rect.size * zoom


## Converts a point inside this control to longitude/latitude (degrees).
func unproject(point: Vector2) -> Vector2:
	var uv := (point - _map_rect.position - _view_offset) / (_map_rect.size * zoom)
	return Vector2(lon_range.x + uv.x * (lon_range.y - lon_range.x), lat_range.y - uv.y * (lat_range.y - lat_range.x))


## Id of the region drawn at this point (control coordinates), or "".
func region_at_point(point: Vector2) -> String:
	if _data == null or not _map_rect.has_point(point):
		return ""
	return _data.region_at(unproject(point))


func _uv(lon_lat: Vector2) -> Vector2:
	return Vector2((lon_lat.x - lon_range.x) / (lon_range.y - lon_range.x), (lat_range.y - lon_lat.y) / (lat_range.y - lat_range.x))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _pressing and not _dragging and event.position.distance_to(_press_pos) > drag_threshold:
			_dragging = true
			mouse_default_cursor_shape = Control.CURSOR_DRAG
			_set_hovered("")
			pan_by(event.position - _press_pos)   # catch up the distance moved before the threshold
		elif _dragging:
			pan_by(event.relative)
		else:
			_set_hovered(region_at_point(event.position))
	elif event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					_pressing = true
					_dragging = false
					_press_pos = event.position
				elif _pressing:
					if not _dragging:
						select_region(region_at_point(event.position))
					_end_drag(event.position)
				accept_event()
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed and _map_rect.has_point(event.position):
					# factor is 1 per wheel notch; touchpads send smaller fractions.
					var notches: float = event.factor if event.factor > 0.0 else 1.0
					var step := pow(zoom_step, notches)
					zoom_at(event.position, zoom * step if event.button_index == MOUSE_BUTTON_WHEEL_UP else zoom / step)
					if not _dragging:
						_set_hovered(region_at_point(event.position))
				accept_event()


func _end_drag(at: Vector2) -> void:
	var was_dragging := _dragging
	_pressing = false
	_dragging = false
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	if was_dragging:
		_set_hovered(region_at_point(at))


func _notification(what: int) -> void:
	# If the window loses focus mid-drag, the release may never arrive: stop dragging.
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and _pressing:
		_end_drag(get_local_mouse_position())


func _get_tooltip(at_position: Vector2) -> String:
	if _dragging:
		return ""
	var id := region_at_point(at_position)
	if id == "":
		return ""
	var r: Dictionary = _data.get_region(id)
	var title := "%s (%s)" % [r.name, id]
	if r.members.size() == 1:
		return title
	var names := PackedStringArray()
	for cid in r.members:
		names.append(_data.get_country(cid).name)
	return title + "\n" + ", ".join(names)


func _set_hovered(id: String) -> void:
	if id == hovered_region_id:
		return
	hovered_region_id = id
	_overlay.queue_redraw()
	hovered_region_changed.emit(id)


func _on_resized() -> void:
	var old_size := _map_rect.size
	_update_map_rect()
	if old_size.x > 0.0:
		_view_offset *= _map_rect.size.x / old_size.x
	_canvas.position = _map_rect.position
	_canvas.size = _map_rect.size
	_apply_view(true)


func _update_map_rect() -> void:
	var aspect := (lon_range.y - lon_range.x) / (lat_range.y - lat_range.x)
	var w := size.x
	var h := w / aspect
	if h > size.y:
		h = size.y
		w = h * aspect
	_map_rect = Rect2((size - Vector2(w, h)) / 2.0, Vector2(w, h))


## Clamps the view so the map covers the frame, positions the content layer,
## and (when the zoom or size changed) rebuilds and redraws the map.
func _apply_view(rebuild: bool) -> void:
	var full := _map_rect.size * zoom
	_view_offset.x = clampf(_view_offset.x, _map_rect.size.x - full.x, 0.0)
	_view_offset.y = clampf(_view_offset.y, _map_rect.size.y - full.y, 0.0)
	_content.position = _view_offset
	if rebuild:
		_content.size = full
		_rebuild_shapes()
		_content.queue_redraw()
		_overlay.queue_redraw()


func _rebuild_shapes() -> void:
	_fills.clear()
	_outlines.clear()
	if _data == null:
		return
	for r in _data.regions:
		var fills: Array[PackedVector2Array] = []
		for cid in r.members:
			for s in _data.get_country(cid).shapes:
				fills.append(_to_content(s.outer))
		var lines: Array[PackedVector2Array] = []
		for ring in r.outlines:
			lines.append(_to_content(ring))
		_fills[r.id] = fills
		_outlines[r.id] = lines


func _to_content(ring: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var scale := _map_rect.size * zoom
	for p in ring:
		out.append(_uv(p) * scale)
	return out


func _content_point(lon_lat: Vector2) -> Vector2:
	return _uv(lon_lat) * _map_rect.size * zoom


func _draw_map() -> void:
	var ocean := get_theme_color(&"ocean", &"WorldMap")
	var land := get_theme_color(&"land", &"WorldMap")
	var border := get_theme_color(&"coast", &"WorldMap")
	var grid := get_theme_color(&"grid", &"WorldMap")
	var border_w := float(get_theme_constant(&"coast_width", &"WorldMap"))
	var area := Rect2(Vector2.ZERO, _content.size)
	_content.draw_rect(area, ocean)
	if grid_step > 0.0:
		var lon := ceilf(lon_range.x / grid_step) * grid_step
		while lon <= lon_range.y:
			_content.draw_line(_content_point(Vector2(lon, lat_range.x)), _content_point(Vector2(lon, lat_range.y)), grid, 1.0)
			lon += grid_step
		var lat := ceilf(lat_range.x / grid_step) * grid_step
		while lat <= lat_range.y:
			_content.draw_line(_content_point(Vector2(lon_range.x, lat)), _content_point(Vector2(lon_range.y, lat)), grid, 1.0)
			lat += grid_step
	redraw_count += 1
	for r in _draw_order:
		var fill: Color = _colors.get(r.id, land)
		for ring in _fills.get(r.id, []):
			_fill(_content, ring, fill)
	for r in _draw_order:
		for ring in _outlines.get(r.id, []):
			_outline(_content, ring, border, border_w)
	_content.draw_rect(area, border * Color(1, 1, 1, 0.35), false, 1.0)


func _draw_overlay() -> void:
	if hovered_region_id != "" and hovered_region_id != selected_region_id:
		_highlight(hovered_region_id, get_theme_color(&"hover", &"WorldMap"), get_theme_color(&"coast", &"WorldMap"), 1.0)
	if selected_region_id != "":
		_highlight(selected_region_id, get_theme_color(&"selected", &"WorldMap"), get_theme_color(&"selected_border", &"WorldMap"),
			float(get_theme_constant(&"selected_border_width", &"WorldMap")))


## Ids of the countries currently pulsing.
func get_active_pulses() -> PackedStringArray:
	return PackedStringArray(_pulses.keys())


## Starts a pulse on a map country (restarts it if already pulsing).
func pulse_region(id: String) -> void:
	if not pulse_enabled or _data == null or not _data.has_region(id):
		return
	_pulses[id] = Time.get_ticks_msec()
	set_process(true)
	_pulse_layer.queue_redraw()


# Remembers which countries already have influence (on start-up and for a new
# world), so only influence appearing for the first time pulses.
func _remember_influenced() -> void:
	_influenced.clear()
	_pulses.clear()
	if _world:
		for id in _world.get_country_ids():
			if _world.get_country(id).ai_influence > 0.0:
				_influenced[id] = true
	if _pulse_layer:
		_pulse_layer.queue_redraw()


func _on_country_changed(id: String, attribute: StringName, value: float) -> void:
	if attribute != &"ai_influence" or value <= 0.0 or _influenced.has(id):
		return
	_influenced[id] = true
	pulse_region(id)


func _process(_delta: float) -> void:
	# Animation only: ages the pulses in real time. Nothing here affects the simulation.
	if _pulses.is_empty():
		set_process(false)
		return
	var now := Time.get_ticks_msec()
	for id in _pulses.keys():
		if (now - _pulses[id]) / 1000.0 >= pulse_duration:
			_pulses.erase(id)
	_pulse_layer.queue_redraw()


func _draw_pulses() -> void:
	var now := Time.get_ticks_msec()
	for id in _pulses:
		var t := clampf((now - _pulses[id]) / 1000.0 / pulse_duration, 0.0, 1.0)
		var fade := 1.0 - t
		var flash := pulse_color
		flash.a = 0.45 * fade * fade
		for ring in _fills.get(id, []):
			_fill(_pulse_layer, ring, flash)
		var line := pulse_color
		line.a = fade
		for ring in _outlines.get(id, []):
			_outline(_pulse_layer, ring, line, lerpf(2.0, 6.0, t))
		# Expanding ring around the country.
		var box := _region_box(id)
		if box.size != Vector2.ZERO:
			var radius := box.size.length() * 0.5 + pulse_ring_growth * t
			var ring_col := pulse_color
			ring_col.a = 0.8 * fade
			_pulse_layer.draw_arc(box.get_center(), radius, 0.0, TAU, 64, ring_col, 2.0, true)


# Bounding box of a region's largest outline, in content coordinates.
func _region_box(id: String) -> Rect2:
	var best := PackedVector2Array()
	for ring in _outlines.get(id, []):
		if ring.size() > best.size():
			best = ring
	if best.is_empty():
		return Rect2()
	var box := Rect2(best[0], Vector2.ZERO)
	for p in best:
		box = box.expand(p)
	return box


func _highlight(id: String, fill: Color, line: Color, width: float) -> void:
	for ring in _fills.get(id, []):
		_fill(_overlay, ring, fill)
	for ring in _outlines.get(id, []):
		_outline(_overlay, ring, line, width)


static func _fill(target: CanvasItem, ring: PackedVector2Array, color: Color) -> void:
	if not Geometry2D.triangulate_polygon(ring).is_empty():
		target.draw_colored_polygon(ring, color)


static func _outline(target: CanvasItem, ring: PackedVector2Array, color: Color, width: float) -> void:
	var closed: PackedVector2Array = ring.duplicate()
	closed.append(ring[0])
	target.draw_polyline(closed, color, width, true)
