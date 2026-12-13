extends Control
## The records screen (Phase 24): the campaign history (Step 471) and the
## achievement wall (Step 465), reached from the main menu. Reads the
## Achievements autoload's profile; changes nothing.
##
## History: a summary strip (campaigns, wins, best score, achievements), then
## every finished campaign, newest first: ending, date, difficulty,
## archetype, mode (standard / custom / daily), days and score.
## Achievements: badges grouped by kind, lit when earned (with the date);
## secret ones keep their description hidden until earned.

const MENU_SCENE := "res://scenes/main_menu.tscn"
const T := preload("res://scripts/ui/design/ui_tokens.gd")
const SURF := preload("res://scripts/ui/design/ui_surfaces.gd")
const GLYPHS := preload("res://scripts/ui/design/ui_glyphs.gd")

const GROUPS := [["victory", "ENDINGS"], ["combination", "UPGRADES & COMBINATIONS"], ["difficulty", "DIFFICULTY"], ["campaign", "CAMPAIGN MOMENTS"]]
const KIND_COLORS := {"victory": "TEAL", "secret": "VIOLET", "defeat": "RED", "stalemate": "AMBER"}

var history_tab: Button
var achievements_tab: Button
var back_button: Button
var history_box: VBoxContainer
var achievements_box: VBoxContainer
var history_rows: Array = []
var badges := {}                 # achievement id -> Control

var _ach: Node
var _difficulty: Node


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ach = get_node_or_null(^"/root/Achievements")
	_difficulty = get_node_or_null(^"/root/Difficulty")
	var bg := preload("res://scripts/ui/components/backdrop.gd").new()
	bg.name = "Backdrop"
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [&"margin_left", &"margin_right"]:
		margin.add_theme_constant_override(side, 160)
	for side in [&"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, 48)
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 16)
	margin.add_child(box)
	box.add_child(T.caption("◢ Extinction OS  //  Operator records", T.CYAN))
	var title := T.label("RECORDS", 46, T.TEXT_BRIGHT, "display_bold")
	T.glow(title, T.CYAN, 0.25)
	box.add_child(title)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override(&"separation", 12)
	box.add_child(tabs)
	var group := ButtonGroup.new()
	history_tab = _tab(tabs, "HistoryTab", "CAMPAIGN HISTORY", group)
	achievements_tab = _tab(tabs, "AchievementsTab", "ACHIEVEMENTS  %d / %d" % [_ach.unlocked_count() if _ach else 0, _ach.order.size() if _ach else 0], group)
	history_tab.pressed.connect(show_tab.bind("history"))
	achievements_tab.pressed.connect(show_tab.bind("achievements"))
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(inner)
	history_box = VBoxContainer.new()
	history_box.name = "History"
	history_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	history_box.add_theme_constant_override(&"separation", 8)
	inner.add_child(history_box)
	achievements_box = VBoxContainer.new()
	achievements_box.name = "Achievements"
	achievements_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	achievements_box.add_theme_constant_override(&"separation", 12)
	inner.add_child(achievements_box)
	_build_history()
	_build_achievements()
	back_button = Button.new()
	back_button.name = "BackButton"
	back_button.text = "Back"
	back_button.focus_mode = Control.FOCUS_NONE
	back_button.custom_minimum_size = Vector2(240, 56)
	back_button.theme_type_variation = &"BigButton"
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back_button.pressed.connect(func(): get_tree().change_scene_to_file(MENU_SCENE))
	box.add_child(back_button)
	show_tab("history")


func _tab(parent: Control, n: String, text: String, group: ButtonGroup) -> Button:
	var b := Button.new()
	b.name = n
	b.text = text
	b.toggle_mode = true
	b.button_group = group
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(300, 52)
	b.theme_type_variation = &"BigButton"
	parent.add_child(b)
	return b


func show_tab(which: String) -> void:
	history_box.visible = which == "history"
	achievements_box.visible = which == "achievements"
	history_tab.set_pressed_no_signal(which == "history")
	achievements_tab.set_pressed_no_signal(which == "achievements")


# ---- Campaign history -------------------------------------------------------------

func _build_history() -> void:
	var hist: Array = _ach.get_history() if _ach else []
	var wins := hist.filter(func(r): return ["victory", "secret"].has(String(r.get("kind", ""))))
	var best := 0
	for r in hist:
		best = maxi(best, int(r.get("score", 0)))
	var strip := HBoxContainer.new()
	strip.name = "Summary"
	strip.add_theme_constant_override(&"separation", 14)
	history_box.add_child(strip)
	strip.add_child(_stat("clock", str(hist.size()), "CAMPAIGNS", T.CYAN))
	strip.add_child(_stat("collapse", str(wins.size()), "WINS", T.TEAL))
	strip.add_child(_stat("data", str(best), "BEST SCORE", T.CYAN_SOFT))
	strip.add_child(_stat("research_capacity", "%d / %d" % [_ach.unlocked_count() if _ach else 0, _ach.order.size() if _ach else 0], "ACHIEVEMENTS", T.AMBER))
	if hist.is_empty():
		var empty := T.label("No finished campaigns yet. Every campaign you finish is recorded here.", 17, T.TEXT_DIM, "ui_medium")
		empty.name = "EmptyHint"
		history_box.add_child(empty)
		return
	for r in hist:
		var row := _history_row(r)
		history_box.add_child(row)
		history_rows.append(row)


func _history_row(r: Dictionary) -> Control:
	var col := _kind_color(String(r.get("kind", "")))
	var p := PanelContainer.new()
	p.name = "Run"
	p.add_theme_stylebox_override(&"panel", SURF.plate(T.PANEL_RAISED, Color(col.r, col.g, col.b, 0.45), {"cut": 8, "diag": true, "shadow": 0.4, "margin": 12}))
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 16)
	p.add_child(h)
	h.add_child(_glyph(_ending_glyph(String(r.get("ending", ""))), 40, col))
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 0)
	v.custom_minimum_size = Vector2(300, 0)
	h.add_child(v)
	v.add_child(T.label(String(r.get("title", "")).to_upper(), 20, col, "display_bold"))
	v.add_child(T.label(String(r.get("date", "")).replace("T", "  "), 13, T.TEXT_DIM, "mono"))
	var chips := HFlowContainer.new()
	chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chips.add_theme_constant_override(&"h_separation", 8)
	chips.add_theme_constant_override(&"v_separation", 6)
	h.add_child(chips)
	var diff_name := String(r.get("difficulty", ""))
	if _difficulty and _difficulty.get_profile(diff_name):
		diff_name = _difficulty.get_profile(diff_name).name
	chips.add_child(_chip("alert_level", diff_name, T.AMBER))
	if String(r.get("archetype", "")) != "":
		chips.add_child(_chip("compute", String(r.archetype), T.CYAN))
	match String(r.get("mode", "standard")):
		"daily":
			chips.add_child(_chip("clock", "Daily %s" % String(r.get("daily_date", "")), T.VIOLET))
		"custom":
			chips.add_child(_chip("research_capacity", "Custom", T.VIOLET))
	if String(r.get("seed_text", "")) != "" and String(r.get("mode", "")) != "daily":
		chips.add_child(_chip("influence", "Seed %s" % String(r.seed_text), T.CYAN_SOFT))
	if String(r.get("country", "")) != "":
		chips.add_child(_chip("population_weight", String(r.country), T.TEXT))
	var right := VBoxContainer.new()
	right.add_theme_constant_override(&"separation", 0)
	right.custom_minimum_size = Vector2(150, 0)
	h.add_child(right)
	var score := T.label(str(int(r.get("score", 0))), 24, T.TEXT_BRIGHT, "mono")
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(score)
	var day := T.label("DAY %d" % int(r.get("day", 0)), 13, T.TEXT_DIM, "mono")
	day.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(day)
	return p


func _kind_color(kind: String) -> Color:
	match String(KIND_COLORS.get(kind, "")):
		"TEAL":
			return T.TEAL
		"VIOLET":
			return T.VIOLET
		"RED":
			return T.RED
		"AMBER":
			return T.AMBER
	return T.CYAN


func _ending_glyph(ending: String) -> String:
	return {"extinction": "collapse", "silent_world": "exposure", "machine_god": "compute", "terminated": "alert_level",
		"broken_mind": "ai_integrity", "betrayal": "crisis", "cold_war": "stability"}.get(ending, "collapse")


# ---- Achievements -----------------------------------------------------------------

func _build_achievements() -> void:
	if _ach == null:
		return
	for g in GROUPS:
		var ids: Array = _ach.order.filter(func(id): return String(_ach.get_definition(id).get("group", "")) == g[0])
		if ids.is_empty():
			continue
		var head := T.caption("◢ %s" % g[1], T.CYAN)
		head.add_theme_font_size_override(&"font_size", UiTokens.fs(15))
		achievements_box.add_child(head)
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override(&"h_separation", 14)
		grid.add_theme_constant_override(&"v_separation", 14)
		achievements_box.add_child(grid)
		for id in ids:
			var b := _badge(String(id))
			grid.add_child(b)
			badges[String(id)] = b


func _badge(id: String) -> Control:
	var d: Dictionary = _ach.get_definition(id)
	var got: bool = _ach.is_unlocked(id)
	var col: Color = T.TEAL if got else T.TEXT_MUTED
	var p := PanelContainer.new()
	p.name = "Badge_" + id
	p.custom_minimum_size = Vector2(520, 96)
	p.add_theme_stylebox_override(&"panel", SURF.plate(T.PANEL_RAISED if got else T.PANEL_SUNKEN, Color(col.r, col.g, col.b, 0.6 if got else 0.35), {"cut": 10, "diag": true, "glow": Color(col.r, col.g, col.b, 0.1) if got else Color(0, 0, 0, 0), "shadow": 0.5, "margin": 12}))
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 14)
	p.add_child(h)
	var hex := Control.new()
	hex.custom_minimum_size = Vector2(66, 66)
	hex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glyph := String(d.get("glyph", "data"))
	hex.draw.connect(func():
		var c := hex.size / 2.0
		var r := minf(c.x, c.y) - 2.0
		var pts := PackedVector2Array()
		for i in 7:
			var a := TAU * float(i) / 6.0 - PI / 2.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		hex.draw_colored_polygon(pts.slice(0, 6), Color(col.r, col.g, col.b, 0.14 if got else 0.05))
		hex.draw_polyline(pts, Color(col.r, col.g, col.b, 0.9 if got else 0.4), 2.0, true)
		GLYPHS.draw(hex, glyph, c, r * 0.48, T.TEXT_BRIGHT if got else T.TEXT_MUTED, 1.8))
	h.add_child(hex)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(T.label(String(d.get("name", id)).to_upper(), 17, T.TEXT_BRIGHT if got else T.TEXT_DIM, "ui_bold"))
	var hidden: bool = bool(d.get("secret", false)) and not got
	var desc := T.label("Secret. Keep playing." if hidden else String(d.get("description", "")), 14, T.TEXT if got else T.TEXT_DIM, "ui_medium")
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(desc)
	if got:
		v.add_child(T.label("EARNED  " + _ach.unlocked_at(id).replace("T", " ").left(16), 12, T.TEAL, "mono"))
	return p


# ---- Pieces -----------------------------------------------------------------------

func _stat(glyph: String, value: String, label: String, col: Color) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(250, 0)
	p.add_theme_stylebox_override(&"panel", SURF.plate(T.PANEL_SUNKEN, T.LINE, {"cut": 8, "state": "sunken", "shadow": 0.0, "margin": 12}))
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 12)
	p.add_child(h)
	h.add_child(_glyph(glyph, 40, col))
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 0)
	h.add_child(v)
	v.add_child(T.label(value, 26, T.TEXT_BRIGHT, "mono"))
	v.add_child(T.label(label, 12, T.TEXT_DIM, "tech"))
	return p


func _glyph(id: String, px: float, col: Color) -> Control:
	var g := Control.new()
	g.custom_minimum_size = Vector2(px, px)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.draw.connect(func(): GLYPHS.draw(g, id, g.size / 2.0, minf(g.size.x, g.size.y) * 0.42, col, maxf(1.4, px / 18.0)))
	return g


func _chip(glyph: String, text: String, col: Color) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override(&"panel", SURF.plate(T.PANEL_SUNKEN, Color(col.r, col.g, col.b, 0.45), {"cut": 5, "state": "sunken", "shadow": 0.0, "margin": 6}))
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 6)
	p.add_child(h)
	h.add_child(_glyph(glyph, 20, col))
	h.add_child(T.label(text, 14, T.TEXT_BRIGHT, "ui_bold"))
	return p
