extends Control
## Intel threat dials (Phase 23, visual-first pass): government awareness,
## trace progress and the coalition's current research as three large ring
## dials with a glyph, a short caption and the percentage. The explanations
## are tooltips. Presentation only: reads the Opposition autoload.

const GLYPHS := preload("res://scripts/ui/design/ui_glyphs.gd")
const SURF := preload("res://scripts/ui/design/ui_surfaces.gd")

var _opp: Node
var _vals := [0.0, 0.0, 0.0]
var _shown := [0.0, 0.0, 0.0]
const TITLES := ["AWARENESS", "TRACE", "COALITION RESEARCH"]
const GLYPH_IDS := ["exposure", "alert_level", "research_capacity"]
const TIPS := ["Global government awareness: how seriously the world perceives the threat. It raises the coalition's alert stage.",
	"Global trace progress: how close the coalition is to locating and neutralising you. At 100% it is over.",
	"Coalition research: completion of the technology the coalition is researching now."]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_opp = get_node_or_null(^"/root/Opposition")
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): _read())
	_read()


func _colors() -> Array:
	return [UiTokens.AMBER, UiTokens.RED, Color(0.42, 0.68, 1.0)]


func _read() -> void:
	if _opp == null or _opp.get_state() == null:
		return
	var st = _opp.get_state()
	var research := 0.0
	var active: String = _opp.get_active_research()
	if active != "":
		var total: float = _opp.get_research_hours(active)
		research = clampf(100.0 * (1.0 - _opp.get_research_hours_left() / maxf(0.01, total)), 0.0, 100.0)
	_vals = [float(st.awareness), float(st.trace_progress), research]
	set_process(true)


func _process(delta: float) -> void:
	var moving := false
	for i in 3:
		if absf(_shown[i] - _vals[i]) > 0.05:
			_shown[i] = lerpf(_shown[i], _vals[i], clampf(delta * 5.0, 0.0, 1.0))
			moving = true
		else:
			_shown[i] = _vals[i]
	queue_redraw()
	if not moving:
		set_process(false)


func _row_rect(i: int) -> Rect2:
	var h := (size.y - 24.0) / 3.0
	return Rect2(Vector2(0, i * (h + 12.0)), Vector2(size.x, h))


func _draw() -> void:
	var cols := _colors()
	var big := UiTokens.font("display")
	var tech := UiTokens.font("tech")
	for i in 3:
		var r := _row_rect(i)
		var face := UiTokens.PANEL_SUNKEN
		face.a = 1.0
		draw_style_box(SURF.plate(face, UiTokens.LINE, {"cut": UiTokens.CUT, "state": "sunken", "shadow": 0.0, "margin": 0}), r)
		var col: Color = cols[i]
		var c := Vector2(r.position.x + r.size.y * 0.5 + 8.0, r.get_center().y)
		var rad := r.size.y * 0.36
		draw_arc(c, rad, 0, TAU, 64, Color(UiTokens.LINE.r, UiTokens.LINE.g, UiTokens.LINE.b, 0.9), 7.0, true)
		# tick marks every 10%
		for t in 10:
			var a := -PI / 2.0 + TAU * t / 10.0
			var d := Vector2(cos(a), sin(a))
			draw_line(c + d * (rad + 7.0), c + d * (rad + 11.0), Color(col.r, col.g, col.b, 0.4), 1.5, true)
		var frac := clampf(_shown[i] / 100.0, 0.0, 1.0)
		if frac > 0.002:
			draw_arc(c, rad, -PI / 2.0, -PI / 2.0 + TAU * frac, 64, Color(col.r, col.g, col.b, 0.25), 14.0, true)
			draw_arc(c, rad, -PI / 2.0, -PI / 2.0 + TAU * frac, 64, col, 7.0, true)
		GLYPHS.draw(self, GLYPH_IDS[i], c, rad * 0.45, col, 2.0)
		var x := c.x + rad + 30.0
		draw_string(tech, Vector2(x, r.position.y + r.size.y * 0.36), TITLES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, UiTokens.fs(13), UiTokens.TEXT_DIM)
		draw_string(big, Vector2(x, r.position.y + r.size.y * 0.74), "%.1f%%" % _shown[i], HORIZONTAL_ALIGNMENT_LEFT, -1, UiTokens.fs(30), col)


func _get_tooltip(at: Vector2) -> String:
	for i in 3:
		if _row_rect(i).has_point(at):
			return TIPS[i]
	return ""
