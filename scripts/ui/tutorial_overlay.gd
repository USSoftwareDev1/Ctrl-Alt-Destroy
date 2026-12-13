extends Control
## The tutorial overlay (Phase 24, Steps 454–464): the briefing card docked on
## the right of the terminal panel, and pulsing brackets around whatever the
## current objective asks the player to use. Visual first: a glyph, a short
## title, one or two lines, a progress gauge when the goal is a number.
##
## Card buttons: GOT IT (explanations, and actions waiting to be read),
## SKIP (this objective), and TURN OFF (prompts off for good, Step 464;
## Settings can turn them back on).
##
## Presentation only. It reports interface events to the Tutorial autoload
## (screens opened, panels opened) and, for objectives marked "pause", pauses
## the clock while the card is shown, resuming it on GOT IT, exactly as the
## player's own pause button would.

const T := preload("res://scripts/ui/design/ui_tokens.gd")
const SURF := preload("res://scripts/ui/design/ui_surfaces.gd")
const GLYPHS := preload("res://scripts/ui/design/ui_glyphs.gd")
const MOTION := preload("res://scripts/ui/design/ui_motion.gd")

const CARD_WIDTH := 470.0

var main: Control
var card: PanelContainer
var glyph_box: Control
var step_label: Label
var title_label: Label
var body_label: Label
var gauge: Control
var gauge_label: Label
var got_it_button: Button
var skip_button: Button
var off_button: Button
var highlight: Control

var _tut: Node
var _clock: Node
var _area: Node
var _glyph := ""
var _showing_finished := false
var _paused_by_us := false
var _flash := 0.0
var _target_rect := Rect2()
var _pulse := 0.0


func _ready() -> void:
	main = get_parent() as Control
	name = "TutorialOverlay"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tut = get_node_or_null(^"/root/Tutorial")
	_clock = get_node_or_null(^"/root/SimClock")
	_area = main.get_node_or_null(^"DisplayArea") if main else null
	_build_highlight()
	_build_card()
	if _tut == null:
		visible = false
		return
	_tut.objective_started.connect(func(_id): _on_started())
	_tut.objective_progress.connect(func(_id, _v, _g): _refresh_gauge())
	_tut.objective_armed.connect(func(_id): _refresh())
	_tut.objective_completed.connect(func(_id): _on_completed())
	_tut.tutorial_finished.connect(_on_finished)
	_tut.tutorial_stopped.connect(func(_r): _hide_all())
	if _area and _area.has_signal("view_changed"):
		_area.view_changed.connect(func(v): _tut.ui_event("view:" + String(v)))
	_wire_ui_events()
	_on_started()


# ---- Building --------------------------------------------------------------------

func _build_card() -> void:
	card = PanelContainer.new()
	card.name = "TutorialCard"
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.custom_minimum_size = Vector2(CARD_WIDTH, 0)
	var face := T.PANEL_RAISED
	face.a = 0.98
	card.add_theme_stylebox_override(&"panel", SURF.plate(face, T.CYAN_DIM, {"cut": 10, "diag": true, "top_bar": T.accent(0.9), "glow": T.accent(0.08), "shadow": 0.7, "margin": 12}))
	add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 6)
	card.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 12)
	v.add_child(head)
	glyph_box = Control.new()
	glyph_box.name = "Glyph"
	glyph_box.custom_minimum_size = Vector2(46, 46)
	glyph_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph_box.draw.connect(_draw_glyph)
	head.add_child(glyph_box)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override(&"separation", 0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(titles)
	step_label = T.label("", 12, T.CYAN, "mono")
	step_label.name = "Step"
	titles.add_child(step_label)
	title_label = T.label("", 20, T.TEXT_BRIGHT, "display_bold")
	title_label.name = "Title"
	title_label.clip_text = true
	titles.add_child(title_label)
	off_button = _small_button("TURN OFF", "Turn tutorial prompts off for good.\nSettings can turn them back on.")
	off_button.name = "TurnOff"
	off_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	off_button.pressed.connect(func(): _tut.disable_permanently())
	head.add_child(off_button)
	body_label = T.label("", 15, T.TEXT, "ui_medium")
	body_label.name = "Body"
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.custom_minimum_size = Vector2(CARD_WIDTH - 24, 0)
	v.add_child(body_label)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override(&"separation", 10)
	v.add_child(foot)
	gauge = Control.new()
	gauge.name = "Gauge"
	gauge.custom_minimum_size = Vector2(150, 26)
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gauge.draw.connect(_draw_gauge)
	foot.add_child(gauge)
	gauge_label = T.label("", 14, T.TEXT_BRIGHT, "mono")
	gauge_label.name = "GaugeValue"
	foot.add_child(gauge_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(spacer)
	skip_button = _small_button("SKIP", "Skip this objective.")
	skip_button.name = "SkipStep"
	skip_button.pressed.connect(func(): _resume(); _tut.skip_objective())
	foot.add_child(skip_button)
	got_it_button = Button.new()
	got_it_button.name = "GotIt"
	got_it_button.text = "GOT IT"
	got_it_button.focus_mode = Control.FOCUS_NONE
	got_it_button.custom_minimum_size = Vector2(118, 34)
	got_it_button.pressed.connect(_on_got_it)
	foot.add_child(got_it_button)
	resized.connect(_place_card)
	if main:
		var term := main.get_node_or_null(^"TerminalPanel") as Control
		if term:
			term.resized.connect(_place_card)
			term.item_rect_changed.connect(_place_card)
	card.resized.connect(_place_card)
	_place_card.call_deferred()


func _small_button(text: String, tip: String) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	b.add_theme_font_override(&"font", T.font("ui_bold"))
	b.add_theme_font_size_override(&"font_size", T.fs(12))
	b.add_theme_color_override(&"font_color", T.TEXT_DIM)
	b.add_theme_color_override(&"font_hover_color", T.TEXT_BRIGHT)
	return b


func _build_highlight() -> void:
	highlight = Control.new()
	highlight.name = "TutorialHighlight"
	highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	highlight.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	highlight.draw.connect(_draw_highlight)
	add_child(highlight)


## Docked on the right of the terminal panel, under its filter bar.
func _place_card() -> void:
	if card == null:
		return
	var term: Control = null
	if main:
		term = main.get_node_or_null(^"TerminalPanel") as Control
	var h := card.get_combined_minimum_size().y
	if term:
		var r := term.get_global_rect()
		var gx := r.end.x - CARD_WIDTH - 14.0
		var gy := r.end.y - h - 10.0
		card.global_position = Vector2(gx, maxf(r.position.y + 8.0, gy)).round()
	else:
		card.position = Vector2(size.x - CARD_WIDTH - 24.0, size.y - h - 24.0)
	card.size = Vector2(CARD_WIDTH, h)


# ---- Interface events ------------------------------------------------------------

func _wire_ui_events() -> void:
	for ev_name in _tut.ui_events:
		var spec: Dictionary = _tut.ui_events[ev_name]
		var n := main.get_node_or_null(NodePath(String(spec.get("path", "")))) if main else null
		var sig := String(spec.get("signal", "pressed"))
		if n == null or not n.has_signal(sig):
			continue
		var args := 0
		for s in n.get_signal_list():
			if s.name == sig:
				args = (s.args as Array).size()
		var report := func(): _tut.ui_event(String(ev_name))
		n.connect(sig, report.unbind(args) if args > 0 else report)


# ---- State -----------------------------------------------------------------------

func _on_started() -> void:
	_showing_finished = false
	var c: Dictionary = _tut.current()
	if c.is_empty():
		_hide_all()
		return
	_refresh()
	_play("panel_open")
	if bool(c.get("pause", false)) and _clock and not _clock.paused:
		_clock.set_paused(true)
		_paused_by_us = true
	# a screen objective whose screen is already open counts at once
	var how: Dictionary = c.get("complete", {})
	if String(how.get("type", "")) == "ui" and _area and _area.has_method("current_view") and String(how.get("event", "")) == "view:" + String(_area.current_view()):
		_tut.ui_event(String(how.event))


func _on_completed() -> void:
	_flash = 1.0
	_play("toggle")


func _on_finished() -> void:
	_resume()
	_showing_finished = true
	var f: Dictionary = _tut.finished_card
	_glyph = String(f.get("glyph", "ai_integrity"))
	step_label.text = "TUTORIAL  //  COMPLETE"
	title_label.text = String(f.get("title", "TRAINING COMPLETE"))
	body_label.text = String(f.get("body", ""))
	gauge.visible = false
	gauge_label.visible = false
	skip_button.visible = false
	off_button.visible = false
	got_it_button.visible = true
	card.visible = true
	_flash = 1.0
	_play("milestone")
	glyph_box.queue_redraw()
	_place_card.call_deferred()


func _refresh() -> void:
	var c: Dictionary = _tut.current()
	if c.is_empty():
		if not _showing_finished:
			_hide_all()
		return
	card.visible = true
	_glyph = String(c.get("glyph", "data"))
	step_label.text = "OBJECTIVE %d / %d" % [_tut.index + 1, _tut.objectives.size()]
	title_label.text = String(c.get("title", ""))
	body_label.text = String(c.get("body", ""))
	off_button.visible = true
	var ack: bool = _tut.needs_acknowledge()
	got_it_button.visible = ack
	skip_button.visible = not ack
	if _tut.armed:
		step_label.text += "  //  DONE"
	_refresh_gauge()
	glyph_box.queue_redraw()
	_place_card.call_deferred()


func _refresh_gauge() -> void:
	var p: Dictionary = _tut.current_progress()
	gauge.visible = not p.is_empty() and not _tut.armed
	gauge_label.visible = gauge.visible
	if gauge.visible:
		gauge_label.text = "%d / %d" % [int(p.value), int(p.goal)]
	gauge.queue_redraw()


func _on_got_it() -> void:
	if _showing_finished:
		_showing_finished = false
		_hide_all()
		return
	_resume()
	_tut.acknowledge()


func _resume() -> void:
	if _paused_by_us and _clock:
		_clock.set_paused(false)
	_paused_by_us = false


func _hide_all() -> void:
	_resume()
	card.visible = false
	_target_rect = Rect2()
	highlight.queue_redraw()


func _play(id: String) -> void:
	var a := get_node_or_null(^"/root/AudioManager")
	if a and a.has_method("play"):
		a.play(id)


# ---- Highlight -------------------------------------------------------------------

## The first target whose screen condition holds and that is on screen.
func target_control() -> Control:
	if _tut == null or not card.visible or _showing_finished or _tut.armed:
		return null
	var view: String = String(_area.current_view()) if _area and _area.has_method("current_view") else ""
	for t in _tut.current().get("targets", []):
		if t.has("view") and String(t.view) != view:
			continue
		if t.has("not_view") and String(t.not_view) == view:
			continue
		var n := main.get_node_or_null(NodePath(String(t.get("path", "")))) as Control
		if n and n.is_visible_in_tree():
			return n
	return null


func _process(delta: float) -> void:
	if _tut == null:
		return
	var t := target_control()
	var r := Rect2()
	if t:
		r = Rect2(t.get_global_rect().position - get_global_rect().position, t.get_global_rect().size)
	var reduced := MOTION.reduced()
	if not reduced:
		_pulse = fmod(_pulse + delta * 1.6, 1.0)
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 1.8)
		glyph_box.queue_redraw()
	if r != _target_rect or (t and not reduced):
		_target_rect = r
		highlight.queue_redraw()


func _draw_highlight() -> void:
	if _target_rect.size == Vector2.ZERO:
		return
	var r := _target_rect.grow(6.0 + 3.0 * sin(_pulse * TAU))
	var col := T.accent(0.65 + 0.35 * sin(_pulse * TAU))
	highlight.draw_rect(r, T.accent(0.05), true)
	var l := minf(22.0, minf(r.size.x, r.size.y) * 0.4)
	var w := 2.5
	for corner in [[r.position, Vector2(1, 0), Vector2(0, 1)], [Vector2(r.end.x, r.position.y), Vector2(-1, 0), Vector2(0, 1)],
			[Vector2(r.position.x, r.end.y), Vector2(1, 0), Vector2(0, -1)], [r.end, Vector2(-1, 0), Vector2(0, -1)]]:
		highlight.draw_line(corner[0], corner[0] + corner[1] * l, col, w, true)
		highlight.draw_line(corner[0], corner[0] + corner[2] * l, col, w, true)


func _draw_glyph() -> void:
	var c := glyph_box.size / 2.0
	var rad := minf(c.x, c.y) - 2.0
	var col := T.CYAN.lerp(T.TEAL, _flash) if not _showing_finished else T.TEAL
	glyph_box.draw_circle(c, rad, Color(col.r, col.g, col.b, 0.1 + 0.2 * _flash))
	glyph_box.draw_arc(c, rad, 0, TAU, 40, Color(col.r, col.g, col.b, 0.8), 1.6, true)
	glyph_box.draw_arc(c, rad + 3.0, -PI * 0.8, -PI * 0.2, 16, Color(col.r, col.g, col.b, 0.45), 1.2, true)
	GLYPHS.draw(glyph_box, _glyph, c, rad * 0.52, T.TEXT_BRIGHT.lerp(col, 0.35), 1.8)


func _draw_gauge() -> void:
	var p: Dictionary = _tut.current_progress() if _tut else {}
	if p.is_empty():
		return
	var frac := clampf(float(p.value) / maxf(1.0, float(p.goal)), 0.0, 1.0)
	var n := 12
	var gap := 3.0
	var w := (gauge.size.x - gap * (n - 1)) / n
	var y := gauge.size.y / 2.0 - 4.0
	for i in n:
		var lit := float(i) < frac * n
		var col := T.CYAN if lit else Color(T.LINE_BRIGHT.r, T.LINE_BRIGHT.g, T.LINE_BRIGHT.b, 0.6)
		gauge.draw_rect(Rect2(i * (w + gap), y, w, 8), col, true)
