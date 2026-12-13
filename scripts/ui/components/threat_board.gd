extends Control
## Intel threat board (Phase 23, visual-first pass): the opposition at a
## glance instead of a written report.
##
##   alert ladder    six chevrons, the current stage lit, its name beneath
##   budget          Defence Budget and its daily income as chips
##   coalition tech  one tile per technology, lit when acquired; the current
##                   research as a progress ring
##   abilities       a card per coalition ability: a status lamp (ready /
##                   active / waiting), its budget cost and cooldown chips;
##                   the full reason is the tooltip
##   countdown       the Final Intervention countdown when it runs
##
## The written report (OppositionIntelReport) stays one click away behind
## the Details toggle. Presentation only: reads the Opposition autoload.

const GLYPHS := preload("res://scripts/ui/design/ui_glyphs.gd")
const SURF := preload("res://scripts/ui/design/ui_surfaces.gd")
const T := preload("res://scripts/ui/design/ui_tokens.gd")

var _opp: Node
var _tech_rects := []    # [Rect2, tooltip]
var _ability_rects := [] # [Rect2, tooltip]
var _accum := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_opp = get_node_or_null(^"/root/Opposition")
	if _opp:
		_opp.alert_stage_changed.connect(func(_a, _b): queue_redraw())
		_opp.upgrade_changed.connect(func(_i, _o): queue_redraw())
		_opp.ability_used.connect(func(_a, _s): queue_redraw())
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): if is_visible_in_tree(): queue_redraw())


func _draw() -> void:
	_tech_rects.clear()
	_ability_rects.clear()
	var face := T.PANEL_SUNKEN
	face.a = 1.0
	draw_style_box(SURF.plate(face, T.LINE, {"cut": T.CUT, "state": "sunken", "shadow": 0.0, "brackets": T.CYAN_DIM, "margin": 0}), Rect2(Vector2.ZERO, size))
	if _opp == null or _opp.get_state() == null:
		return
	var st = _opp.get_state()
	var disp := T.font("display")
	var tech := T.font("tech")
	var mono := T.font("mono_bold")
	var x0 := 28.0
	var y := 26.0
	# --- alert ladder
	draw_string(tech, Vector2(x0, y + 12), "ALERT STAGE", HORIZONTAL_ALIGNMENT_LEFT, -1, T.fs(12), T.TEXT_DIM)
	y += 24.0
	var stages: Array = _opp.get_alert_stages()
	var n := maxi(6, stages.size())
	var cur: int = int(st.alert_stage)
	var cw := minf(96.0, (size.x * 0.58 - x0) / n)
	for i in n:
		var px := x0 + i * cw
		var lit := i <= cur
		var col := T.TEAL.lerp(T.RED, float(i) / maxf(1.0, n - 1))
		var pts := PackedVector2Array([Vector2(px, y), Vector2(px + cw - 14, y), Vector2(px + cw - 2, y + 15), Vector2(px + cw - 14, y + 30), Vector2(px, y + 30), Vector2(px + 12, y + 15)])
		draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.9 if lit else 0.12))
		if i == cur:
			var o := pts.duplicate()
			o.append(pts[0])
			draw_polyline(o, col.lightened(0.4), 2.0, true)
		draw_string(mono, Vector2(px + cw * 0.38, y + 21), str(i), HORIZONTAL_ALIGNMENT_LEFT, -1, T.fs(13), T.BG_DEEP if lit else T.TEXT_MUTED)
	draw_string(disp, Vector2(x0, y + 60), String(_opp.get_alert_stage_name()).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, T.fs(18), T.TEAL.lerp(T.RED, float(cur) / maxf(1.0, n - 1)))
	# --- budget chips, right of the ladder
	var bx := size.x * 0.62
	_stat_chip(Vector2(bx, 50), "government_capacity", "%d" % int(st.defense_budget), "DEFENCE BUDGET", T.AMBER)
	_stat_chip(Vector2(bx + 190, 50), "economic_health", "+%d/d" % int(_opp.get_daily_budget()), "INCOME ×%s" % str(snappedf(_opp.get_budget_multiplier(), 0.01)), T.AMBER.lerp(T.TEXT, 0.3))
	y += 92.0
	# --- endgame countdown
	var cd_left: int = _opp.get_endgame_hours_left()
	if cd_left > 0:
		draw_rect(Rect2(x0, y, size.x - x0 * 2, 44), Color(T.RED.r, T.RED.g, T.RED.b, 0.14))
		draw_rect(Rect2(x0, y, size.x - x0 * 2, 44), T.RED, false, 1.5)
		GLYPHS.draw(self, "clock", Vector2(x0 + 24, y + 22), 12.0, T.RED, 2.0)
		draw_string(disp, Vector2(x0 + 48, y + 30), "FINAL INTERVENTION  %d H" % cd_left, HORIZONTAL_ALIGNMENT_LEFT, -1, T.fs(18), T.RED)
		y += 60.0
	# --- coalition technologies
	draw_string(tech, Vector2(x0, y + 12), "COALITION TECHNOLOGY", HORIZONTAL_ALIGNMENT_LEFT, -1, T.fs(12), T.TEXT_DIM)
	y += 24.0
	var ids: PackedStringArray = _opp.get_upgrade_ids()
	var active: String = _opp.get_active_research()
	var tile := 34.0
	var per_row := maxi(1, int((size.x * 0.62 - x0) / (tile + 6)))
	for i in ids.size():
		var r := Rect2(x0 + (i % per_row) * (tile + 6), y + (i / per_row) * (tile + 6), tile, tile)
		var owned: bool = _opp.owns_upgrade(ids[i])
		var is_active := ids[i] == active
		var col := Color(0.42, 0.68, 1.0)
		draw_rect(r, Color(col.r, col.g, col.b, 0.85 if owned else (0.25 if is_active else 0.08)))
		draw_rect(r, col if owned or is_active else Color(T.LINE.r, T.LINE.g, T.LINE.b, 0.9), false, 1.5 if is_active else 1.0)
		GLYPHS.draw(self, "research_capacity", r.get_center(), tile * 0.3, T.BG_DEEP if owned else Color(col.r, col.g, col.b, 0.7 if is_active else 0.35), 1.4)
		var d = _opp.get_upgrade_definition(ids[i])
		_tech_rects.append([r, "%s  ·  %s" % [d.name if d else ids[i], "acquired" if owned else ("researching" if is_active else "not acquired")]])
	var rows := ceili(float(ids.size()) / per_row)
	# current research ring, right
	var rc := Vector2(size.x * 0.62 + 60, y + 44)
	draw_arc(rc, 34, 0, TAU, 48, Color(T.LINE.r, T.LINE.g, T.LINE.b, 0.9), 6.0, true)
	if active != "":
		var total: float = _opp.get_research_hours(active)
		var frac := clampf(1.0 - _opp.get_research_hours_left() / maxf(0.01, total), 0.0, 1.0)
		draw_arc(rc, 34, -PI / 2.0, -PI / 2.0 + TAU * frac, 48, Color(0.42, 0.68, 1.0), 6.0, true)
		var ad = _opp.get_upgrade_definition(active)
		draw_string(disp, Vector2(rc.x + 50, rc.y - 4), String(ad.name if ad else active).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, size.x - rc.x - 70, T.fs(14), T.TEXT_BRIGHT)
		draw_string(tech, Vector2(rc.x + 50, rc.y + 18), "%d H LEFT" % ceili(_opp.get_research_hours_left()), HORIZONTAL_ALIGNMENT_LEFT, -1, T.fs(12), Color(0.42, 0.68, 1.0))
	else:
		draw_string(tech, Vector2(rc.x + 50, rc.y + 5), "IDLE", HORIZONTAL_ALIGNMENT_LEFT, -1, T.fs(13), T.TEXT_MUTED)
	GLYPHS.draw(self, "research_capacity", rc, 14.0, Color(0.42, 0.68, 1.0), 1.8)
	y += maxf(rows * (tile + 6), 90.0) + 18.0
	# --- abilities
	draw_string(tech, Vector2(x0, y + 12), "COALITION ABILITIES", HORIZONTAL_ALIGNMENT_LEFT, -1, T.fs(12), T.TEXT_DIM)
	y += 24.0
	var aids: PackedStringArray = _opp.get_ability_ids()
	var cols := 3
	var cwid := (size.x - x0 * 2 - (cols - 1) * 10) / cols
	var ch := 56.0
	for i in aids.size():
		var ad: Dictionary = _opp.get_ability_definition(aids[i])
		var r := Rect2(x0 + (i % cols) * (cwid + 10), y + (i / cols) * (ch + 8), cwid, ch)
		if r.end.y > size.y - 10:
			break
		var left_h: int = _opp.get_ability_hours_left(aids[i])
		var why: PackedStringArray = _opp.get_ability_blockers(aids[i])
		var lamp := T.TEAL if why.is_empty() else T.AMBER
		var status := "ready" if why.is_empty() else "; ".join(why)
		if left_h > 0:
			lamp = T.RED
			status = "ACTIVE, %d h left" % left_h
		var cf := T.PANEL_RAISED
		cf.a = 1.0
		draw_style_box(SURF.plate(cf, T.LINE, {"cut": 5, "slice": 7, "shadow": 0.3, "margin": 0}), r)
		var lc := Vector2(r.position.x + 18, r.get_center().y)
		draw_circle(lc, 9, Color(lamp.r, lamp.g, lamp.b, 0.18))
		draw_circle(lc, 5, lamp)
		draw_string(T.font("ui_bold"), Vector2(r.position.x + 36, r.position.y + 24), String(ad.name), HORIZONTAL_ALIGNMENT_LEFT, cwid - 44, T.fs(14), T.TEXT_BRIGHT)
		draw_string(tech, Vector2(r.position.x + 36, r.position.y + 44), "%d BUDGET   ·   %d H" % [int(ad.cost), int(ad.cooldown_hours)], HORIZONTAL_ALIGNMENT_LEFT, cwid - 44, T.fs(11), T.TEXT_DIM)
		_ability_rects.append([r, "%s\n%s" % [ad.name, status]])


func _stat_chip(at: Vector2, glyph: String, value: String, label: String, col: Color) -> void:
	var r := Rect2(at, Vector2(178, 52))
	var cf := T.PANEL_RAISED
	cf.a = 1.0
	draw_style_box(SURF.plate(cf, Color(col.r, col.g, col.b, 0.4), {"cut": 5, "slice": 7, "shadow": 0.3, "margin": 0}), r)
	GLYPHS.draw(self, glyph, at + Vector2(24, 26), 11.0, col, 1.7)
	draw_string(T.font("mono_bold"), at + Vector2(46, 26), value, HORIZONTAL_ALIGNMENT_LEFT, -1, T.fs(17), col)
	draw_string(T.font("tech"), at + Vector2(46, 43), label, HORIZONTAL_ALIGNMENT_LEFT, 128, T.fs(10), T.TEXT_DIM)


func _get_tooltip(at: Vector2) -> String:
	for e in _tech_rects + _ability_rects:
		if (e[0] as Rect2).has_point(at):
			return e[1]
	return ""
