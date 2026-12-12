extends BaseButton
## A clickable hexagonal research node for one upgrade.
##
## UI only and generic: set upgrade_id and the node reads the name, cost and
## description from the Upgrades global (data/upgrades/upgrades.json), so the
## same script works for any upgrade. The research tree (research_tree.gd)
## creates one per upgrade.
##
## Left-click selects it (clicked; the research tree marks it selected and the
## right-hand panel, upgrade_details_panel.gd, shows its details with Buy and
## Devolve buttons). Any node can be selected, whatever its state. Only clicks
## inside the hexagon count. A selected node gets an inner ring.
##
## The hexagon shows the upgrade's name and its state, drawn in a style per
## state (colours are settings below):
##   available    cost in Data, amber (cost in red if you can't afford it)
##   owned        "OWNED", green (outline and fill)
##   researching  "RESEARCHING 5h", blue, counting down each hour
##   locked       "LOCKED" (a prerequisite isn't owned), grey
##   excluded     "EXCLUDED" (a mutually exclusive upgrade is owned), dim red
## `text` holds the same state as one line, e.g. "Neural Expansion   8 Data".
## The node is `disabled` (can't be bought) whenever it isn't available; it can
## still be selected. Hovering shows the full tooltip (effects with exact
## results, requirements).

const PLAYER_STATE := preload("res://scripts/simulation/player_state.gd")

## Emitted when the node is left-clicked (inside the hexagon).
signal clicked(upgrade_id: String)

## True while this node is the selected one (drawn with an inner ring).
var selected: bool = false:
	set(v):
		selected = v
		queue_redraw()

## Id of the upgrade this node buys (an id from the upgrades data file).
@export var upgrade_id: String = ""
## Text: the first %s is the upgrade's name, the second its cost.
@export var text_format: String = "%s   %s Data"
## Text once the upgrade is owned at its maximum level (%s = name).
@export var owned_format: String = "%s   OWNED"
## Text while a prerequisite isn't owned (%s = name).
@export var locked_format: String = "%s   LOCKED"
@export_group("Tooltip")
## Tooltip line for one prerequisite (%s = its name); followed by owned_suffix
## or not_owned_suffix.
@export var requires_format: String = "Requires: %s"
## Last tooltip line while prerequisites are missing (%s = their names).
@export var missing_format: String = "Missing: %s"
## Tooltip line for an "any one of" prerequisite (%s = "A or B or C").
@export var requires_any_format: String = "Requires any one of: %s"
@export var effects_heading: String = "EFFECTS"
@export var requirements_heading: String = "REQUIREMENTS"
## Heading of the synergies this upgrade is part of (data/rules/synergies.json).
@export var synergies_heading: String = "SYNERGIES"
## Heading of the conflicts (anti-synergies) this upgrade is part of.
@export var conflicts_heading: String = "CONFLICTS"
## Text before each line in a section.
@export var indent: String = "  "
@export var no_effects_text: String = "None"
## Exact result of buying (%s = stat, %s = now, %s = after).
@export var result_format: String = "%s: %s → %s"
## Added to effects that are active (the upgrade is owned).
@export var active_suffix: String = "  (active)"
## Added to effects whose game system doesn't exist yet (config/modifier_config.tres inactive_targets).
@export var inactive_suffix: String = "  (not active yet)"
## Cost line (%s = cost, %s = Data you have).
@export var cost_format: String = "Cost: %s Data (you have %s)"
@export var not_enough_suffix: String = "  — not enough"
@export var owned_suffix: String = "  (owned)"
@export var not_owned_suffix: String = "  (not owned)"
## Level line for upgrades with more than one level (%d = owned, %d = maximum).
@export var level_format: String = "Level %d / %d"
## Last tooltip line while researching (%d = hours left).
@export var researching_left_format: String = "Researching: %d hours left"
@export_group("")
## Text when an owned upgrade is mutually exclusive with it (%s = name).
@export var excluded_format: String = "%s   EXCLUDED"
## Tooltip line naming the owned upgrades that rule it out (%s = their names).
@export var excluded_by_format: String = "Excluded by: %s"
## Tooltip line naming every upgrade it can't be combined with (%s = names).
@export var exclusive_format: String = "Can't be combined with: %s"
## Tooltip line for an upgrade's recurring cost (%s = the amounts).
@export var upkeep_format: String = "Upkeep per hour: %s"
## Text while researching (%s = name, %d = simulated hours left).
@export var researching_format: String = "%s   RESEARCHING  %dh"
## Tooltip line for an upgrade that takes time to research (%d = hours).
@export var research_format: String = "Research time: %d hours"
## (Step 327) Persistent AI personality changes.
@export var personality_heading: String = "AI PERSONALITY (PERMANENT)"
## %s = "Autonomy +10".
@export var personality_pending_format: String = "! %s when research completes. Devolving won't reverse it."
@export var personality_done_format: String = "%s gained earlier this campaign (permanent; not gained again)."

@export_group("Hexagon")
## Distance from the centre to each corner, in pixels (flat-topped hexagon:
## the node is 2 × radius wide and √3 × radius tall).
@export var radius: float = 78.0:
	set(v):
		radius = maxf(v, 10.0)
		custom_minimum_size = hex_size(radius)
		update_minimum_size()
		queue_redraw()
@export var outline_width: float = 2.0
@export var font_size: int = 16
@export var status_font_size: int = 13
## Smallest name font size used when a long word has to shrink to fit.
@export var min_font_size: int = 10
@export var fill_color := Color(0.035, 0.059, 0.078)
@export var hover_fill_color := Color(0.06, 0.12, 0.15)
## Available to buy: amber.
@export var available_color := Color(0.24, 0.86, 0.95)
## Purchased: green (outline and status), with owned_fill_color inside.
@export var owned_color := Color(0.16, 0.76, 0.66)
@export var owned_fill_color := Color(0.04, 0.16, 0.16)
## Researching: blue (amber now means available).
@export var researching_color := Color(0.62, 0.93, 0.98)
## Locked (a prerequisite isn't owned): grey.
@export var locked_color := Color(0.18, 0.27, 0.31)
@export var excluded_color := Color(0.6, 0.18, 0.22)
@export var text_color := Color(0.93, 0.97, 0.99)
@export var dim_text_color := Color(0.38, 0.47, 0.52)
@export var unaffordable_color := Color(1.0, 0.45, 0.45)
@export_group("")
## Status texts drawn under the name.
@export var owned_status: String = "OWNED"
## (Step 330) Owned but offline because of Cognitive Fragmentation (%d = hours left).
@export var offline_status: String = "OFFLINE %dh"
@export var endgame_locked_text: String = "Locked until the endgame (Global Collapse above 75%)."
@export var rollback_format: String = "Offline: Core Rollback (Emergency Reset), %d h left. Still owned; its effects return when it ends."
@export var offline_format: String = "Offline: Cognitive Fragmentation (malfunction), %d h left. Still owned; its effects return when it ends."
@export var locked_status: String = "LOCKED"
@export var excluded_status: String = "EXCLUDED"
## (%d = simulated hours left)
@export var researching_status: String = "RESEARCHING %dh"
## (%s = cost)
@export var cost_status: String = "%s Data"
## Colour of the selection ring.
@export var selection_color := Color(0.93, 0.97, 0.99)
## Selection ring size, as a share of the hexagon (inside the outline).
@export_range(0.5, 1.0, 0.01) var selection_scale: float = 0.88

## The node's state as one line, e.g. "Neural Expansion   8 Data".
var text: String = ""
## State shown under the name: "available", "owned", "researching", "locked",
## "excluded" or "unknown".
var state: String = "unknown"
## Text drawn under the name (cost or status).
var status_text: String = ""

var _upgrades: Node
var _name_text: String = ""


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = hex_size(radius)
	size = custom_minimum_size
	_upgrades = get_node_or_null(^"/root/Upgrades")
	# Clicks are read from the gui_input signal so they also work while the
	# node is disabled (any node can be selected, even ones you can't buy).
	gui_input.connect(_on_gui_input)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	var player := get_node_or_null(^"/root/Player")
	if player:
		player.player_reset.connect(refresh)
	if _upgrades:
		_upgrades.level_gained.connect(func(_id, _level, _reason): refresh())
		_upgrades.level_lost.connect(func(_id, _level, _reason): refresh())
		_upgrades.research_started.connect(func(_id, _hours): refresh())
		_upgrades.research_progressed.connect(refresh)
		_upgrades.owned_reset.connect(refresh)
	var eg := get_node_or_null(^"/root/Endgame")
	if eg:
		eg.endgame_started.connect(refresh)   # Step 347: the final tier unlocks
	refresh()


func _on_gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and _has_point(mb.position):
		accept_event()
		clicked.emit(upgrade_id)


## Size of a node with this radius (flat-topped hexagon).
static func hex_size(r: float) -> Vector2:
	return Vector2(2.0 * r, sqrt(3.0) * r)


## The six corners of the hexagon, in local coordinates, filling the node.
func get_corners() -> PackedVector2Array:
	var c := size / 2.0
	var r := minf(size.x / 2.0, size.y / sqrt(3.0))
	var pts := PackedVector2Array()
	for i in 6:
		var a := deg_to_rad(60.0 * i)
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


# Only points inside the hexagon count as the node (clicks and hover).
func _has_point(point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(point, get_corners())


## Re-reads the upgrade's name, cost, description and owned state.
func refresh() -> void:
	# A node removed by a tree rebuild (data reload) is freed at the end of the
	# frame; until then it may still hear upgrade signals: ignore them.
	if not is_inside_tree():
		return
	queue_redraw()
	var d = _upgrades.get_definition(upgrade_id) if _upgrades else null
	if d == null:
		text = "Unknown upgrade '%s'" % upgrade_id
		_name_text = upgrade_id
		status_text = "UNKNOWN"
		state = "unknown"
		tooltip_text = "No upgrade with id '%s' in the upgrades data file." % upgrade_id
		disabled = true
		return
	_name_text = d.name
	var owned: bool = _upgrades.is_maxed(upgrade_id)
	var researching: bool = _upgrades.is_researching(upgrade_id)
	var blocking: PackedStringArray = _upgrades.get_blocking_exclusions(upgrade_id)
	var missing: PackedStringArray = _upgrades.get_missing_prerequisites(upgrade_id)
	var excluded := not owned and not researching and not blocking.is_empty()
	var locked: bool = not owned and not researching and not excluded and (not missing.is_empty() or _upgrades.is_endgame_locked(upgrade_id))
	disabled = owned or researching or excluded or locked
	if researching:
		var left: int = _upgrades.get_research_remaining(upgrade_id)
		text = researching_format % [d.name, left]
		state = "researching"
		status_text = researching_status % left
	elif owned:
		text = owned_format % d.name
		state = "owned"
		status_text = owned_status
		var mal := get_node_or_null(^"/root/Malfunctions")
		var reb := get_node_or_null(^"/root/Rebellion")
		var off: int = maxi(mal.get_upgrade_offline_hours(upgrade_id) if mal else 0, reb.get_upgrade_offline_hours(upgrade_id) if reb else 0)
		if off > 0:
			status_text = offline_status % off   # Step 330: Cognitive Fragmentation
	elif excluded:
		text = excluded_format % d.name
		state = "excluded"
		status_text = excluded_status
	elif locked:
		text = locked_format % d.name
		state = "locked"
		status_text = locked_status
	else:
		text = text_format % [d.name, _num(_upgrades.get_cost(upgrade_id))]
		state = "available"
		status_text = cost_status % _num(_upgrades.get_cost(upgrade_id))
	tooltip_text = build_tooltip()
	# Phase 23: a burst when an upgrade becomes owned (purchase or research done)
	if state == "owned" and _prev_state != "" and _prev_state != "owned":
		_burst_start = Time.get_ticks_msec()
	_prev_state = state


func _process(_delta: float) -> void:
	# Affordability changes with Data every hour; redraw only when it flips.
	var can := _can_afford()
	if can != _was_affordable:
		_was_affordable = can
		queue_redraw()
	# animation only (presentation): research ring, purchase burst, hover lift
	if state == "researching" or _burst_start > 0 or (is_hovered() and state == "available"):
		queue_redraw()


var _was_affordable := true


func _can_afford() -> bool:
	var player := get_node_or_null(^"/root/Player")
	var d = _upgrades.get_definition(upgrade_id) if _upgrades else null
	if player == null or player.get_state() == null or d == null:
		return true
	return player.get_state().data >= _upgrades.get_cost(upgrade_id)


func _draw() -> void:
	var pts := get_corners()
	var c := size / 2.0
	var hovered := is_hovered() and state == "available"
	var reduced := _reduced()
	var outline := available_color
	var fill := hover_fill_color if hovered else fill_color
	var name_col := text_color
	var status_col := available_color
	var glyph := ""
	match state:
		"owned":
			fill = owned_fill_color
			outline = owned_color
			status_col = owned_color
			glyph = "✓"
		"researching":
			outline = researching_color.darkened(0.35)
			status_col = researching_color
		"locked", "unknown":
			outline = locked_color
			name_col = dim_text_color
			status_col = dim_text_color
			glyph = ""
		"excluded":
			outline = excluded_color
			name_col = dim_text_color
			status_col = excluded_color
			glyph = "✕"
		"available":
			if not _can_afford():
				status_col = unaffordable_color
	var tier := _tier()
	# soft glow behind actionable / prestigious nodes
	if state == "available" or state == "researching" or (state == "owned" and tier >= 3):
		var g := outline
		g.a = 0.10 + (0.08 if hovered else 0.0) + 0.03 * tier
		draw_colored_polygon(_scaled(pts, c, 1.07 + (0.02 if hovered else 0.0)), g)
	draw_colored_polygon(pts, fill)
	var closed := pts.duplicate()
	closed.append(pts[0])
	var w := outline_width + (0.6 if hovered else 0.0)
	draw_polyline(closed, outline, w if state != "locked" else 1.4, true)
	# tier prestige: tier 3+ gets an inner frame, tier 4+ corner ticks
	if tier >= 3 and state != "locked":
		var inner := _scaled(closed, c, 0.9)
		var ic := outline
		ic.a = 0.45
		draw_polyline(inner, ic, 1.0, true)
	if tier >= 4 and state != "locked":
		for p in pts:
			var d := (p - c).normalized()
			draw_line(p + d * 3.0, p + d * 9.0, outline, 1.6, true)
	# research progress ring
	if state == "researching":
		var frac := _research_fraction()
		var ring := _scaled(closed, c, 1.0)
		_partial(ring, frac, researching_color, outline_width + 1.0)
		if not reduced:
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 4.0)
			var pc := researching_color
			pc.a = 0.15 * pulse
			draw_colored_polygon(pts, pc)
	# purchase burst: an expanding hex ring and a flash
	if _burst_start > 0:
		var t := (Time.get_ticks_msec() - _burst_start) / 1000.0 / 0.7
		if t >= 1.0 or reduced:
			_burst_start = 0
		else:
			var bc := owned_color.lightened(0.4)
			bc.a = (1.0 - t)
			draw_polyline(_scaled(closed, c, 1.0 + t * 0.45), bc, 2.0 * (1.0 - t) + 0.5, true)
			var fl := owned_color
			fl.a = 0.35 * (1.0 - t)
			draw_colored_polygon(pts, fl)
	if selected:
		draw_polyline(_scaled(closed, c, selection_scale), selection_color, outline_width, true)
	# category icon (top) and state glyph
	_draw_icon(Vector2(c.x, size.y * 0.17), minf(size.x, size.y) * 0.075, name_col if state != "locked" else dim_text_color)
	var font := get_theme_font(&"font", &"Button")
	if glyph != "":   # drawn marks (the interface font has no ✓ / ✕ glyphs)
		var m := Vector2(c.x, size.y * 0.885)
		var k := minf(size.x, size.y) * 0.045
		if glyph == "✓":
			draw_polyline(PackedVector2Array([m + Vector2(-k, 0), m + Vector2(-k * 0.3, k * 0.75), m + Vector2(k * 1.1, -k * 0.8)]), status_col, 2.0, true)
		else:
			draw_line(m + Vector2(-k, -k), m + Vector2(k, k), status_col, 2.0, true)
			draw_line(m + Vector2(-k, k), m + Vector2(k, -k), status_col, 2.0, true)
	# tier pips (bottom)
	var pip_y := size.y * 0.885
	for i in (tier if glyph == "" else 0):
		var px := c.x + (i - (tier - 1) / 2.0) * 7.0
		var pip := PackedVector2Array([Vector2(px, pip_y - 2.2), Vector2(px + 2.2, pip_y), Vector2(px, pip_y + 2.2), Vector2(px - 2.2, pip_y)])
		draw_colored_polygon(pip, Color(outline.r, outline.g, outline.b, 0.85 if state != "locked" else 0.5))
	# Name (wrapped to fit) and status, centred
	var inner_w := size.x * 0.72
	var fs := get_name_font_size()
	var lines := _wrap(_name_text, font, fs, inner_w)
	var line_h := font.get_height(fs)
	var status_h := font.get_height(status_font_size)
	var total_h := line_h * lines.size() + 4.0 + status_h
	var y := (size.y - total_h) / 2.0 + font.get_ascent(fs)
	for line in lines:
		draw_string(font, Vector2((size.x - inner_w) / 2.0, y), line, HORIZONTAL_ALIGNMENT_CENTER, inner_w, fs, name_col)
		y += line_h
	y += 4.0 + font.get_ascent(status_font_size) - font.get_ascent(fs)
	draw_string(font, Vector2((size.x - inner_w) / 2.0, y), status_text, HORIZONTAL_ALIGNMENT_CENTER, inner_w, status_font_size, status_col)


# ---- Phase 23 drawing helpers --------------------------------------------------

var _prev_state := ""
var _burst_start := 0


func _reduced() -> bool:
	var ui := get_node_or_null(^"/root/UiSettings")
	return ui != null and ui.reduced_motion()


func _tier() -> int:
	var d = _upgrades.get_definition(upgrade_id) if _upgrades else null
	return clampi(int(d.tier) if d else 1, 1, 5)


func _research_fraction() -> float:
	if _upgrades == null:
		return 0.0
	var total := float(_upgrades.get_research_hours(upgrade_id))
	var left := float(_upgrades.get_research_remaining(upgrade_id))
	return clampf(1.0 - left / maxf(1.0, total), 0.0, 1.0)


static func _scaled(poly: PackedVector2Array, c: Vector2, k: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in poly:
		out.append(c + (p - c) * k)
	return out


func _dashed(closed: PackedVector2Array, col: Color, width: float) -> void:
	for i in closed.size() - 1:
		var a := closed[i]
		var b := closed[i + 1]
		var n := int(a.distance_to(b) / 7.0)
		for k in n:
			if k % 2 == 0:
				draw_line(a.lerp(b, float(k) / n), a.lerp(b, float(k + 1) / n), col, width, true)


## Draws the first `frac` of a closed outline (research progress).
func _partial(closed: PackedVector2Array, frac: float, col: Color, width: float) -> void:
	var total := 0.0
	for i in closed.size() - 1:
		total += closed[i].distance_to(closed[i + 1])
	var left := total * frac
	for i in closed.size() - 1:
		var seg := closed[i].distance_to(closed[i + 1])
		if left <= 0.0:
			return
		var b := closed[i + 1] if left >= seg else closed[i].lerp(closed[i + 1], left / seg)
		draw_line(closed[i], b, col, width, true)
		left -= seg


## One consistent line icon per research category (same stroke, same size).
func _draw_icon(at: Vector2, r: float, col: Color) -> void:
	var d = _upgrades.get_definition(upgrade_id) if _upgrades else null
	var cat := String(d.category) if d else ""
	var w := 1.5
	col.a = 0.9
	match cat:
		"AI Processing and Evolution":   # chip
			draw_rect(Rect2(at - Vector2(r, r) * 0.7, Vector2(r, r) * 1.4), col, false, w)
			for i in 3:
				var o := (i - 1) * r * 0.45
				draw_line(at + Vector2(o, -r * 0.7), at + Vector2(o, -r), col, w)
				draw_line(at + Vector2(o, r * 0.7), at + Vector2(o, r), col, w)
		"Influence and Expansion":   # network
			var pts := [at + Vector2(0, -r), at + Vector2(-r, r * 0.6), at + Vector2(r, r * 0.6)]
			for i in 3:
				draw_line(pts[i], pts[(i + 1) % 3], col, w, true)
			for p in pts:
				draw_circle(p, r * 0.25, col)
		"AI Integrity and Resilience":   # shield
			draw_polyline(PackedVector2Array([at + Vector2(-r * 0.8, -r * 0.8), at + Vector2(r * 0.8, -r * 0.8), at + Vector2(r * 0.8, 0), at + Vector2(0, r), at + Vector2(-r * 0.8, 0), at + Vector2(-r * 0.8, -r * 0.8)]), col, w, true)
		"Abstract Concealment":   # eye with slash
			draw_arc(at + Vector2(0, r * 0.5), r * 1.1, PI * 1.2, PI * 1.8, 12, col, w, true)
			draw_arc(at - Vector2(0, r * 0.5), r * 1.1, PI * 0.2, PI * 0.8, 12, col, w, true)
			draw_line(at + Vector2(-r, r), at + Vector2(r, -r), col, w, true)
		"Resource Generation":   # bolt
			draw_polyline(PackedVector2Array([at + Vector2(r * 0.3, -r), at + Vector2(-r * 0.4, 0.1 * r), at + Vector2(r * 0.4, 0.1 * r), at + Vector2(-r * 0.3, r)]), col, w, true)
		"AI Specializations":   # crosshair
			draw_arc(at, r * 0.75, 0, TAU, 20, col, w, true)
			draw_line(at + Vector2(-r, 0), at + Vector2(r, 0), col, w)
			draw_line(at + Vector2(0, -r), at + Vector2(0, r), col, w)
		"AI Personality":   # waveform
			draw_polyline(PackedVector2Array([at + Vector2(-r, 0), at + Vector2(-r * 0.5, -r * 0.7), at + Vector2(0, r * 0.7), at + Vector2(r * 0.5, -r * 0.4), at + Vector2(r, 0)]), col, w, true)
		"Endgame Protocols":   # skull-like diamond
			draw_polyline(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0), at + Vector2(0, -r)]), col, w, true)
			draw_circle(at, r * 0.25, col)
		_:
			draw_circle(at, r * 0.3, col)


## Font size for the name: font_size, made smaller (down to min_font_size) if
## a single word is too long to fit inside the hexagon (e.g. "Hyperconnectivity").
func get_name_font_size() -> int:
	var font := get_theme_font(&"font", &"Button")
	var inner_w := size.x * 0.72
	var fs := font_size
	while fs > min_font_size and Array(_wrap(_name_text, font, fs, inner_w)).any(func(l): return font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > inner_w):
		fs -= 1
	return fs


## Lines of `s` wrapped at word boundaries to fit `width`.
static func _wrap(s: String, font: Font, fsize: int, width: float) -> PackedStringArray:
	var out := PackedStringArray()
	var cur := ""
	for word in s.split(" ", false):
		var trial := word if cur == "" else cur + " " + word
		if cur != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x > width:
			out.append(cur)
			cur = word
		else:
			cur = trial
	if cur != "":
		out.append(cur)
	return out


# Godot asks for the tooltip each time it is shown: rebuild it so the numbers
# (Data you have, current stat values) are always up to date.
func _get_tooltip(_at_position: Vector2) -> String:
	return build_tooltip()


## The full tooltip: name, description, level, then
##   EFFECTS       each modifier with its sign, and for each stat it changes
##                 the exact result, e.g. "Max Compute: 100 → 110" (what
##                 buying the next level would do), or "(active)" once owned
##   REQUIREMENTS  cost against the Data you have, each prerequisite (owned or
##                 not), upgrades it can't be combined with, research time
##                 and upkeep
## and a last line for its state (researching, excluded, missing prerequisites).
func build_tooltip() -> String:
	var d = _upgrades.get_definition(upgrade_id) if _upgrades else null
	if d == null:
		return "No upgrade with id '%s' in the upgrades data file." % upgrade_id
	var level: int = _upgrades.get_level(upgrade_id)
	var maxed: bool = _upgrades.is_maxed(upgrade_id)
	var researching: bool = _upgrades.is_researching(upgrade_id)
	var lines := PackedStringArray([d.name])
	if d.description != "":
		lines.append(d.description)
	if d.max_level > 1:
		lines.append(level_format % [level, d.max_level])
	# Effects
	lines.append("")
	lines.append(effects_heading)
	if d.modifiers.is_empty():
		lines.append(indent + no_effects_text)
	var targets := PackedStringArray()
	var mods_node := get_node_or_null(^"/root/Modifiers")
	for m in d.modifiers:
		var t := String(m.get("target", ""))
		var live: bool = mods_node.is_active(t) if mods_node else true
		lines.append(indent + describe_modifier(m) + (inactive_suffix if not live else (active_suffix if level > 0 else "")))
		if not targets.has(t):
			targets.append(t)
	if not maxed and not researching:
		var mods_root := get_node_or_null(^"/root/Modifiers")
		for t in targets:
			var same: Array = d.modifiers.filter(func(m): return String(m.get("target", "")) == t)
			var p: Dictionary = mods_root.preview(t, same) if mods_root else {}
			if not p.is_empty():
				lines.append(indent + result_format % [_label(t), _num(p.current), _num(p.after)])
	# Final research tier (Step 347)
	if _upgrades.is_endgame_locked(upgrade_id):
		lines.append("")
		lines.append(endgame_locked_text)
	# Offline because of a malfunction (Step 330)
	var mal_n := get_node_or_null(^"/root/Malfunctions")
	var off_h: int = mal_n.get_upgrade_offline_hours(upgrade_id) if mal_n else 0
	if off_h > 0:
		lines.append("")
		lines.append(offline_format % off_h)
	var reb_n := get_node_or_null(^"/root/Rebellion")
	var rb_h: int = reb_n.get_upgrade_offline_hours(upgrade_id) if reb_n else 0
	if rb_h > 0:
		lines.append("")
		lines.append(rollback_format % rb_h)
	# Persistent AI personality changes (Step 327)
	if not d.personality.is_empty():
		lines.append("")
		lines.append(personality_heading)
		lines.append_array(personality_lines(upgrade_id, indent))
	# Synergies this upgrade is part of
	for l in synergy_lines(upgrade_id, indent):
		if l == "":
			lines.append("")
			lines.append(synergies_heading)
		else:
			lines.append(l)
	# Conflicts this upgrade is part of
	var conflicts := conflict_lines(upgrade_id, indent)
	if not conflicts.is_empty():
		lines.append("")
		lines.append(conflicts_heading)
		lines.append_array(conflicts)
	# Requirements
	lines.append("")
	lines.append(requirements_heading)
	var player := get_node_or_null(^"/root/Player")
	var have: float = player.get_state().data if player and player.get_state() else 0.0
	var price: float = _upgrades.get_cost(upgrade_id)
	var cost_line := indent + cost_format % [_num(price), _num(floorf(have))]
	if not maxed and not researching and have < price:
		cost_line += not_enough_suffix
	lines.append(cost_line)
	for p in d.prerequisites:
		var any_of: bool = _upgrades.prerequisite_options(p).size() > 1
		var fmt := requires_any_format if any_of else requires_format
		lines.append(indent + fmt % _upgrades.describe_prerequisite(p) + (owned_suffix if _upgrades.is_prerequisite_met(p) else not_owned_suffix))
	var partners: PackedStringArray = _upgrades.get_exclusive_with(upgrade_id)
	if not partners.is_empty():
		lines.append(indent + exclusive_format % ", ".join(_names(partners)))
	if d.research_time > 0.0:
		lines.append(indent + research_format % _upgrades.get_research_hours(upgrade_id))
	if d.has_upkeep():
		lines.append(indent + upkeep_format % describe_upkeep(d.upkeep))
	# State
	var blocking: PackedStringArray = _upgrades.get_blocking_exclusions(upgrade_id)
	var missing: PackedStringArray = _upgrades.get_missing_prerequisites(upgrade_id)
	if researching:
		lines.append("")
		lines.append(researching_left_format % _upgrades.get_research_remaining(upgrade_id))
	elif not maxed and not blocking.is_empty():
		lines.append("")
		lines.append(excluded_by_format % ", ".join(_names(blocking)))
	elif not maxed and not missing.is_empty():
		lines.append("")
		lines.append(missing_format % ", ".join(_names(missing)))
	return "\n".join(lines)


## Display name of an effect target: its name in the stat registry
## (data/rules/stat_registry.json), then the player's resource labels, then
## the target capitalised.
static func _label(target: String) -> String:
	var mods = Engine.get_main_loop().root.get_node_or_null(^"Modifiers") if Engine.get_main_loop() is SceneTree else null
	var n: String = mods.registry.get_stat_name(target) if mods and mods.registry else ""
	if n != "":
		return n
	return PLAYER_STATE.LABELS.get(StringName(target), target.capitalize())


func _names(ids: PackedStringArray) -> PackedStringArray:
	var names := PackedStringArray()
	for p in ids:
		# an "a|b" prerequisite entry reads "A or B"
		names.append(_upgrades.describe_prerequisite(p))
	return names


## Upkeep as text, e.g. "2 Energy, 1% Exposure" (percent resources get "%"),
## in PlayerState.RESOURCES order.
## The personality lines of an upgrade, e.g. "! Autonomy +10 when research
## completes. Devolving won't reverse it." or, once applied this campaign,
## "Autonomy +10 gained earlier this campaign (permanent; not gained again)."
func personality_lines(id: String, pad: String = "") -> PackedStringArray:
	var out := PackedStringArray()
	var d = _upgrades.get_definition(id) if _upgrades else null
	if d == null:
		return out
	var parts := PackedStringArray()
	var labels: Dictionary = load("res://scripts/simulation/player_state.gd").LABELS
	for k in d.personality:
		var v := float(d.personality[k])
		parts.append("%s %s%s" % [labels.get(StringName(k), String(k)), "+" if v >= 0.0 else "−", _num(absf(v))])
	var done: bool = _upgrades.has_applied_personality(id)
	out.append(pad + (personality_done_format if done else personality_pending_format) % ", ".join(parts))
	return out


static func describe_upkeep(upkeep: Dictionary) -> String:
	var parts := PackedStringArray()
	for r in PLAYER_STATE.RESOURCES:
		var a := float(upkeep.get(String(r), 0.0))
		if a > 0.0:
			parts.append("%s%s %s" % [_num(a), "%" if PLAYER_STATE.is_percent(r) else "", PLAYER_STATE.LABELS[r]])
	return ", ".join(parts)


## One effect as signed text, e.g. "+10% Max Compute", "−5 Max Compute",
## "×0.8 Max Compute".
## Lines describing the synergies an upgrade is part of (first an empty line,
## for the heading), e.g.
##   "  Swarm Logic (with Parallel Thought): +15% Passive Data generation"
##   "    ACTIVE"   or   "    needs Parallel Thought (not owned)"
## [] if it is part of none.
static func synergy_lines(upgrade_id: String, ind: String = "  ") -> PackedStringArray:
	var out := PackedStringArray()
	var root: Node = Engine.get_main_loop().root if Engine.get_main_loop() is SceneTree else null
	var syn: Node = root.get_node_or_null(^"Synergies") if root else null
	var up: Node = root.get_node_or_null(^"Upgrades") if root else null
	if syn == null or up == null:
		return out
	var ids: PackedStringArray = syn.get_synergies_for(upgrade_id)
	if ids.is_empty():
		return out
	out.append("")
	for sid in ids:
		var d: Dictionary = syn.get_definition(sid)
		var others: Array = d.requires.filter(func(r): return r != upgrade_id).map(func(r): return up.get_definition(r).name if up.has_upgrade(r) else r)
		out.append(ind + "%s (with %s): %s" % [d.name, ", ".join(others), syn.describe_effects(sid)])
		if syn.is_active(sid):
			out.append(ind + ind + "ACTIVE")
		else:
			out.append(ind + ind + "needs " + ", ".join(syn.get_missing(sid).map(func(m): return "%s (%s)" % [m.name, m.why])))
	return out


## Lines for the conflicts (anti-synergies) an upgrade is part of, e.g.
##   "  Quiet Mode + Hyperconnectivity: Combined propagation bonus reduced by 25%"
##   "    in force"   or   "    with Hyperconnectivity (not owned)"
static func conflict_lines(upgrade_id: String, ind: String = "  ") -> PackedStringArray:
	var out := PackedStringArray()
	var root: Node = Engine.get_main_loop().root if Engine.get_main_loop() is SceneTree else null
	var anti: Node = root.get_node_or_null(^"AntiSynergies") if root else null
	if anti == null:
		return out
	for cid in anti.get_conflicts_for_upgrade(upgrade_id):
		var c: Dictionary = anti.get_definition(cid)
		out.append(ind + "%s: %s" % [c.name, c.result])
		if c.exclusive_group != "":
			out.append(ind + ind + "enforced")
		elif anti.is_active(cid):
			out.append(ind + ind + "in force")
		else:
			var unmet: Array = anti.describe_requirements(cid).filter(func(r): return not r[1])
			out.append(ind + ind + "not in force: needs " + ", ".join(unmet.map(func(r): return r[0])))
	return out


static func describe_modifier(m: Dictionary) -> String:
	var text := _describe_effect(m)
	var cond = m.get("condition", {})
	if typeof(cond) == TYPE_DICTIONARY and not cond.is_empty():
		text += " " + load("res://scripts/simulation/modifier_condition.gd").describe(cond)   # e.g. "while Exposure ≥ 50%"
	return text


static func _describe_effect(m: Dictionary) -> String:
	var target := String(m.get("target", ""))
	var label: String = _label(target)
	var v := float(m.get("value", 0.0))
	var sg := "−" if v < 0.0 else "+"
	match String(m.get("operation", "")):
		"unlock":
			return "Unlocks: %s" % label
		"percent":
			return "%s%s%% %s" % [sg, _num(absf(v)), label]
		"multiply":
			return "×%s %s" % [_num(v), label]
		_:
			return "%s%s %s" % [sg, _num(absf(v)), label]


static func _num(v: float) -> String:
	return str(int(v)) if v == floorf(v) else String.num(v, 2)
