extends Control
## The new-game screen (Phase 19): choose the campaign's difficulty (Step 373)
## and the AI's starting archetype (Step 382, with its description and icon,
## Step 383) before the game begins, i.e. before choosing a starting country.
## Reached from the main menu and the results screen; Begin opens the game,
## where the player then chooses a starting country.
##
## Phase 24 adds the campaign mode (Standard, Custom Scenario with editable
## starting conditions, Step 472, or the offline Daily Challenge, Step 474),
## a world seed (Step 473), unlockable starting modifiers (Step 470) and
## locked archetypes (Step 469), all applied through the Scenario autoload.

const GAME_SCENE := "res://scenes/main.tscn"
const MENU_SCENE := "res://scenes/main_menu.tscn"
const PROFILE := preload("res://scripts/simulation/difficulty_profile.gd")
const ICON := preload("res://scripts/ui/archetype_icon.gd")
const GLYPHS := preload("res://scripts/ui/design/ui_glyphs.gd")
const T := preload("res://scripts/ui/design/ui_tokens.gd")
const SURF := preload("res://scripts/ui/design/ui_surfaces.gd")

var difficulty_buttons := {}     # id -> Button
var difficulty_detail: Label
var begin_button: Button
var back_button: Button
var selected_difficulty := ""
var archetype_buttons := {}      # id -> Button
var archetype_detail: Label
var selected_archetype := ""
var content: VBoxContainer

## Phase 24
var mode := "standard"
var mode_buttons := {}           # mode -> Button
var modifier_buttons := {}       # id -> Button
var selected_modifiers: Array = []
var seed_edit: LineEdit
var custom_sliders := {}         # key -> HSlider
var custom_box: Control
var daily_panel: Control
var daily_spec := {}
var _standard_only: Array[Control] = []   # hidden in the daily challenge

var _difficulty: Node
var _archetypes: Node
var _scenario: Node
var _ach: Node


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_difficulty = get_node_or_null(^"/root/Difficulty")
	_archetypes = get_node_or_null(^"/root/Archetypes")
	_scenario = get_node_or_null(^"/root/Scenario")
	_ach = get_node_or_null(^"/root/Achievements")
	var bg := preload("res://scripts/ui/components/backdrop.gd").new()
	bg.name = "Backdrop"
	add_child(bg)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in [&"margin_left", &"margin_right"]:
		margin.add_theme_constant_override(side, 160)
	for side in [&"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, 48)
	scroll.add_child(margin)
	content = VBoxContainer.new()
	content.add_theme_constant_override(&"separation", 16)
	margin.add_child(content)
	content.add_child(T.caption("◢ Extinction OS  //  Campaign setup", T.CYAN))
	var title := T.label("NEW CAMPAIGN", 46, T.TEXT_BRIGHT, "display_bold")
	T.glow(title, T.CYAN, 0.25)
	content.add_child(title)
	_build_modes()
	_build_daily()
	_build_custom()
	var diff_head := _section("DIFFICULTY")
	var row := HBoxContainer.new()
	row.name = "DifficultyRow"
	row.add_theme_constant_override(&"separation", 16)
	content.add_child(row)
	var group := ButtonGroup.new()
	for id in (_difficulty.get_ids() if _difficulty else PackedStringArray()):
		var p = _difficulty.get_profile(id)
		var b := Button.new()
		b.name = "Difficulty_" + id
		b.text = p.name
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(220, 60)
		b.theme_type_variation = &"BigButton"
		b.tooltip_text = p.description
		b.pressed.connect(choose_difficulty.bind(id))
		row.add_child(b)
		difficulty_buttons[id] = b
	difficulty_detail = Label.new()
	difficulty_detail.name = "DifficultyDetail"
	difficulty_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_style(difficulty_detail)
	var diff_frame := _framed(difficulty_detail)
	content.add_child(diff_frame)
	_standard_only.append_array([diff_head, row, diff_frame])
	_build_extra()
	_build_modifiers()
	_build_seed()
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override(&"separation", 20)
	content.add_child(buttons)
	back_button = _button(buttons, "BackButton", "Back")
	back_button.pressed.connect(func(): get_tree().change_scene_to_file(MENU_SCENE))
	begin_button = _button(buttons, "BeginButton", "Begin")
	begin_button.pressed.connect(begin)
	choose_difficulty(_difficulty.current_id if _difficulty else "")
	set_mode("standard")
	_refresh_begin()


# ---- Modes (Phase 24) ---------------------------------------------------------------

const MODE_INFO := {
	"standard": ["STANDARD", "data", "Choose a difficulty, an archetype and up to two starting modifiers."],
	"custom": ["CUSTOM SCENARIO", "research_capacity", "Edit the starting conditions. Achievements are off in custom scenarios."],
	"daily": ["DAILY CHALLENGE", "clock", "Today's seeded campaign: the same world and set-up for everyone, worked out offline from the date."],
}


func _build_modes() -> void:
	_section("MODE")
	var row := HBoxContainer.new()
	row.name = "ModeRow"
	row.add_theme_constant_override(&"separation", 16)
	content.add_child(row)
	var group := ButtonGroup.new()
	for m in ["standard", "custom", "daily"]:
		var b := Button.new()
		b.name = "Mode_" + m
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(300, 64)
		b.theme_type_variation = &"BigButton"
		b.text = "      " + String(MODE_INFO[m][0])
		b.tooltip_text = String(MODE_INFO[m][2])
		b.pressed.connect(set_mode.bind(m))
		var g := _glyph(String(MODE_INFO[m][1]), 34, T.CYAN)
		g.position = Vector2(18, 15)
		b.add_child(g)
		row.add_child(b)
		mode_buttons[m] = b


func set_mode(m: String) -> void:
	mode = m if MODE_INFO.has(m) else "standard"
	if mode_buttons.has(mode):
		mode_buttons[mode].set_pressed_no_signal(true)
	var daily := mode == "daily"
	for c in _standard_only:
		c.visible = not daily
	daily_panel.visible = daily
	custom_box.visible = mode == "custom"
	if daily:
		daily_spec = _scenario.daily_spec() if _scenario else {}
		_fill_daily()
	_refresh_begin()


# ---- Daily challenge (Step 474) -------------------------------------------------------

var _daily_text: Label
var _daily_chips: HFlowContainer


func _build_daily() -> void:
	var box := HBoxContainer.new()
	box.add_theme_constant_override(&"separation", 20)
	var big := _glyph("clock", 72, T.AMBER)
	big.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(big)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(v)
	_daily_text = T.label("", 24, T.TEXT_BRIGHT, "display_bold")
	_daily_text.name = "DailyTitle"
	v.add_child(_daily_text)
	_daily_chips = HFlowContainer.new()
	_daily_chips.name = "DailyChips"
	_daily_chips.add_theme_constant_override(&"h_separation", 10)
	_daily_chips.add_theme_constant_override(&"v_separation", 8)
	v.add_child(_daily_chips)
	daily_panel = _framed(box)
	daily_panel.name = "DailyPanel"
	content.add_child(daily_panel)


func _fill_daily() -> void:
	if daily_spec.is_empty():
		return
	_daily_text.text = "DAILY CHALLENGE  //  %s" % String(daily_spec.date)
	for c in _daily_chips.get_children():
		c.queue_free()
	var p = _difficulty.get_profile(String(daily_spec.difficulty)) if _difficulty else null
	var a = _archetypes.get_definition(String(daily_spec.archetype)) if _archetypes else null
	var m: Dictionary = _scenario.get_modifier(String(daily_spec.modifier)) if _scenario else {}
	_daily_chips.add_child(_chip("alert_level", p.name if p else String(daily_spec.difficulty), T.AMBER))
	_daily_chips.add_child(_chip("compute", a.name if a else String(daily_spec.archetype), a.icon.get("color", "#ffffff") if a else T.CYAN))
	if not m.is_empty():
		_daily_chips.add_child(_chip(String(m.get("glyph", "data")), String(m.name), T.TEAL, String(m.description)))
	_daily_chips.add_child(_chip("influence", "World %d" % int(daily_spec.seed), T.CYAN_SOFT))
	var rec: Dictionary = _ach.daily_record(String(daily_spec.date)) if _ach else {}
	if rec.is_empty():
		_daily_chips.add_child(_chip("clock", "Not attempted yet", T.TEXT_DIM))
	else:
		_daily_chips.add_child(_chip("collapse", "Best %d  ·  %s  ·  %d attempt%s" % [int(rec.best_score), String(rec.best_ending), int(rec.attempts), "" if int(rec.attempts) == 1 else "s"], T.TEAL))


# ---- Custom scenario (Step 472) -------------------------------------------------------

func _build_custom() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 10)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 12)
	v.add_child(head)
	head.add_child(T.label("STARTING CONDITIONS", 18, T.TEXT_BRIGHT, "display_bold"))
	var note := T.label("Achievements are off in custom scenarios.", 14, T.AMBER, "ui_medium")
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(note)
	var grid := GridContainer.new()
	grid.name = "CustomGrid"
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 48)
	grid.add_theme_constant_override(&"v_separation", 8)
	v.add_child(grid)
	if _scenario:
		for k in _scenario.custom_order:
			var spec: Dictionary = _scenario.custom_specs[k]
			var row := HBoxContainer.new()
			row.add_theme_constant_override(&"separation", 10)
			row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(_glyph(String(spec.get("glyph", "data")), 26, T.CYAN))
			var l := T.label(String(spec.label), 15, T.TEXT, "ui_medium")
			l.custom_minimum_size = Vector2(250, 0)
			row.add_child(l)
			var s := HSlider.new()
			s.name = "Slider_" + String(k)
			s.min_value = float(spec.min)
			s.max_value = float(spec.max)
			s.step = float(spec.get("step", 1))
			s.value = float(spec.get("default", spec.min))
			s.custom_minimum_size = Vector2(240, 26)
			s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			s.focus_mode = Control.FOCUS_NONE
			row.add_child(s)
			var val := T.label(str(int(s.value)), 16, T.TEXT_BRIGHT, "mono")
			val.custom_minimum_size = Vector2(56, 0)
			val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			row.add_child(val)
			s.value_changed.connect(func(x): val.text = str(int(x)))
			grid.add_child(row)
			custom_sliders[k] = s
	custom_box = _framed(v)
	custom_box.name = "CustomBox"
	content.add_child(custom_box)


func custom_values() -> Dictionary:
	var out := {}
	for k in custom_sliders:
		out[k] = custom_sliders[k].value
	return out


# ---- Archetypes (Step 382; locks Step 469) ---------------------------------------------

func _build_extra() -> void:
	var head := _section("AI ARCHETYPE")
	var row := HBoxContainer.new()
	row.name = "ArchetypeRow"
	row.add_theme_constant_override(&"separation", 14)
	content.add_child(row)
	var group := ButtonGroup.new()
	for id in (_archetypes.get_ids() if _archetypes else PackedStringArray()):
		var a = _archetypes.get_definition(id)
		var locked := not archetype_unlocked(id)
		var b := Button.new()
		b.name = "Archetype_" + id
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(200, 278)
		b.tooltip_text = a.description if not locked else "LOCKED\n" + _requirement_text("archetypes", id)
		b.disabled = locked
		b.pressed.connect(choose_archetype.bind(id))
		var box := VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
		b.add_child(box)
		box.add_theme_constant_override(&"separation", 8)
		var icon = ICON.new()
		icon.name = "Icon"
		icon.custom_minimum_size = Vector2(136, 136)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon.set_icon(a.icon, id)
		box.add_child(icon)
		var nm := T.label(a.name.to_upper(), 20, icon.color if not locked else T.TEXT_MUTED, "display_bold")
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not locked:
			T.glow(nm, icon.color, 0.3)
		box.add_child(nm)
		var tg := T.label(a.tagline if not locked else "LOCKED", 14, T.TEXT if not locked else T.AMBER, "ui_medium" if not locked else "ui_bold")
		tg.name = "Tagline"
		tg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(tg)
		if locked:
			icon.modulate = Color(0.35, 0.38, 0.42, 0.7)
			var lock := _lock_glyph(28)
			lock.position = Vector2(200 - 40, 12)
			b.add_child(lock)
			var req := T.label(_requirement_name("archetypes", id), 12, T.TEXT_DIM, "tech")
			req.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			req.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			req.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(req)
		_style_card(b, icon.color if not locked else T.TEXT_MUTED)
		b.mouse_entered.connect(func(): if not b.disabled: icon.lit = 1.0)
		b.mouse_exited.connect(func(): icon.lit = 1.0 if b.button_pressed else 0.0)
		b.toggled.connect(func(on): icon.lit = 1.0 if on else 0.0)
		row.add_child(b)
		archetype_buttons[id] = b
	archetype_detail = Label.new()
	archetype_detail.name = "ArchetypeDetail"
	archetype_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	archetype_detail.text = "Choose the AI's archetype."
	_detail_style(archetype_detail)
	var frame := _framed(archetype_detail)
	content.add_child(frame)
	_standard_only.append_array([head, row, frame])


func archetype_unlocked(id: String) -> bool:
	return _ach == null or _ach.is_archetype_unlocked(id)


func choose_archetype(id: String) -> void:
	var a = _archetypes.get_definition(id) if _archetypes else null
	if a == null or not archetype_unlocked(id):
		return
	selected_archetype = id
	archetype_buttons[id].button_pressed = true
	var mods := PackedStringArray()
	for m in a.modifiers:
		mods.append(_archetypes.describe_modifier(m))
	if not a.random_modifiers.is_empty():
		mods.append("%d random bonuses rolled at the start" % int(a.random_modifiers.count))
	for k in a.starting_resources:
		mods.append("Starts with %s %s%s" % [String(k).capitalize().replace("Ai ", "AI "), _archetypes.fmt(a.starting_resources[k]), "%" if k == "ai_integrity" else ""])
	archetype_detail.text = "%s\n%s\n%s" % [a.description, a.starting_description, "   ·   ".join(mods)]
	_refresh_begin()


# ---- Starting modifiers (Step 470) ------------------------------------------------------

func _build_modifiers() -> void:
	var head := _section("STARTING MODIFIERS  //  UP TO %d" % (int(_scenario.max_starting_modifiers) if _scenario else 2))
	var flow := HFlowContainer.new()
	flow.name = "ModifierRow"
	flow.add_theme_constant_override(&"h_separation", 12)
	flow.add_theme_constant_override(&"v_separation", 12)
	content.add_child(flow)
	_standard_only.append_array([head, flow])
	if _scenario == null:
		return
	for id in _scenario.modifier_order:
		var m: Dictionary = _scenario.get_modifier(id)
		var locked: bool = _ach != null and not _ach.is_modifier_unlocked(id)
		var b := Button.new()
		b.name = "Modifier_" + String(id)
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = locked
		b.custom_minimum_size = Vector2(250, 68)
		b.tooltip_text = String(m.description) if not locked else "LOCKED\n" + _requirement_text("starting_modifiers", id)
		b.toggled.connect(func(on): toggle_modifier(String(id), on))
		var col: Color = T.TEAL if not locked else T.TEXT_MUTED
		var g := _glyph(String(m.get("glyph", "data")), 30, col)
		g.position = Vector2(12, 19)
		b.add_child(g)
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override(&"separation", 0)
		v.position = Vector2(54, 9)
		v.size = Vector2(186, 50)
		b.add_child(v)
		v.add_child(T.label(String(m.name).to_upper(), 14, T.TEXT_BRIGHT if not locked else T.TEXT_MUTED, "ui_bold"))
		var d := T.label(String(m.description) if not locked else "Locked: " + _requirement_name("starting_modifiers", id), 12, T.TEXT_DIM, "ui_medium")
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(186, 0)
		v.add_child(d)
		if locked:
			var lock := _lock_glyph(18)
			lock.position = Vector2(226, 44)
			b.add_child(lock)
		_style_card(b, col)
		flow.add_child(b)
		modifier_buttons[id] = b


func toggle_modifier(id: String, on: bool) -> void:
	var limit: int = int(_scenario.max_starting_modifiers) if _scenario else 2
	if on:
		if selected_modifiers.has(id):
			return
		if selected_modifiers.size() >= limit or (_ach and not _ach.is_modifier_unlocked(id)):
			modifier_buttons[id].set_pressed_no_signal(false)
			return
		selected_modifiers.append(id)
	else:
		selected_modifiers.erase(id)


# ---- World seed (Step 473) --------------------------------------------------------------

func _build_seed() -> void:
	var head := _section("WORLD SEED")
	var row := HBoxContainer.new()
	row.name = "SeedRow"
	row.add_theme_constant_override(&"separation", 12)
	content.add_child(row)
	seed_edit = LineEdit.new()
	seed_edit.name = "SeedEdit"
	seed_edit.placeholder_text = "Designed world (leave empty)"
	seed_edit.custom_minimum_size = Vector2(360, 46)
	seed_edit.max_length = 40
	row.add_child(seed_edit)
	var rnd := Button.new()
	rnd.name = "RandomSeed"
	rnd.text = "Random"
	rnd.focus_mode = Control.FOCUS_NONE
	rnd.custom_minimum_size = Vector2(130, 46)
	rnd.pressed.connect(func(): seed_edit.text = str(randi_range(1, 999999999)))
	row.add_child(rnd)
	var hint := T.label("Any number or word. The same seed always builds the same world.", 14, T.TEXT_DIM, "ui_medium")
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(hint)
	_standard_only.append_array([head, row])


# ---- Shared pieces ------------------------------------------------------------------------

func _section(text: String) -> Label:
	var l := T.caption("◢ " + text, T.CYAN)
	l.add_theme_font_size_override(&"font_size", UiTokens.fs(15))
	content.add_child(l)
	return l


func _detail_style(l: Label) -> void:
	l.add_theme_font_override(&"font", T.font("ui_medium"))
	l.add_theme_font_size_override(&"font_size", UiTokens.fs(17))
	l.add_theme_color_override(&"font_color", T.TEXT)


func _framed(c: Control) -> PanelContainer:
	var p := PanelContainer.new()
	var face := T.PANEL_SUNKEN
	face.a = 0.92
	p.add_theme_stylebox_override(&"panel", SURF.plate(face, T.LINE, {"cut": T.CUT, "state": "sunken", "shadow": 0.0, "margin": 16}))
	p.add_child(c)
	return p


## A card: a raised plate lit in the given colour.
func _style_card(b: Button, col: Color) -> void:
	var face := T.PANEL_RAISED
	face.a = 1.0
	var a := func(al: float) -> Color: return Color(col.r, col.g, col.b, al)
	b.add_theme_stylebox_override(&"normal", SURF.plate(face, T.LINE_BRIGHT.darkened(0.2), {"cut": 12, "diag": true, "shadow": 0.6, "margin": 12}))
	b.add_theme_stylebox_override(&"disabled", SURF.plate(face.darkened(0.25), T.LINE, {"cut": 12, "diag": true, "shadow": 0.4, "margin": 12}))
	b.add_theme_stylebox_override(&"hover", SURF.plate(face.lerp(col, 0.06), a.call(0.7), {"cut": 12, "diag": true, "glow": a.call(0.16), "outer_glow": a.call(0.2), "shadow": 0.65, "margin": 12}))
	var sel := SURF.plate(face.lerp(col, 0.12), col, {"cut": 12, "diag": true, "glow": a.call(0.24), "outer_glow": a.call(0.3), "brackets": col.lightened(0.4), "bar": a.call(0.95), "shadow": 0.6, "margin": 12})
	b.add_theme_stylebox_override(&"pressed", sel)
	b.add_theme_stylebox_override(&"hover_pressed", sel)
	b.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())


func _button(parent: Control, n: String, label: String) -> Button:
	var b := Button.new()
	b.name = n
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(240, 56)
	b.theme_type_variation = &"BigButton"
	parent.add_child(b)
	return b


func _glyph(id: String, px: float, col: Color) -> Control:
	var g := Control.new()
	g.custom_minimum_size = Vector2(px, px)
	g.size = Vector2(px, px)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.draw.connect(func(): GLYPHS.draw(g, id, g.size / 2.0, minf(g.size.x, g.size.y) * 0.42, col, maxf(1.4, px / 18.0)))
	return g


## A small padlock drawn in vectors.
func _lock_glyph(px: float) -> Control:
	var g := Control.new()
	g.size = Vector2(px, px)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.draw.connect(func():
		var s := g.size
		var col := T.AMBER
		g.draw_rect(Rect2(s.x * 0.18, s.y * 0.45, s.x * 0.64, s.y * 0.5), col, false, 2.0)
		g.draw_arc(Vector2(s.x / 2.0, s.y * 0.45), s.x * 0.22, PI, TAU, 12, col, 2.0, true)
		g.draw_circle(Vector2(s.x / 2.0, s.y * 0.68), 2.0, col))
	return g


## A chip: glyph + text on a sunken pill.
func _chip(glyph: String, text: String, col: Variant, tip: String = "") -> Control:
	var c: Color = Color.from_string(col, T.CYAN) if col is String else col
	var p := PanelContainer.new()
	var face := T.PANEL_RAISED
	p.add_theme_stylebox_override(&"panel", SURF.plate(face, Color(c.r, c.g, c.b, 0.55), {"cut": 6, "shadow": 0.3, "margin": 8}))
	p.tooltip_text = tip
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 8)
	p.add_child(h)
	h.add_child(_glyph(glyph, 24, c))
	h.add_child(T.label(text, 16, T.TEXT_BRIGHT, "ui_bold"))
	return p


func _requirement_name(kind: String, id: String) -> String:
	if _ach == null:
		return ""
	var req: String = _ach.requirement(kind, id)
	return String(_ach.get_definition(req).get("name", req))


func _requirement_text(kind: String, id: String) -> String:
	if _ach == null:
		return ""
	var req: String = _ach.requirement(kind, id)
	var d: Dictionary = _ach.get_definition(req)
	return "Unlock with the achievement %s: %s" % [String(d.get("name", req)), String(d.get("description", ""))]


# ---- Difficulty ---------------------------------------------------------------------------

func choose_difficulty(id: String) -> void:
	if _difficulty == null or _difficulty.get_profile(id) == null:
		return
	selected_difficulty = id
	difficulty_buttons[id].button_pressed = true
	difficulty_detail.text = describe_difficulty(_difficulty.get_profile(id))
	_refresh_begin()


## "Description" then each multiplier, e.g. "Player Data income ×1.3".
static func describe_difficulty(p: RefCounted) -> String:
	var parts := PackedStringArray()
	for k in PROFILE.MODIFIER_TARGETS:
		parts.append("%s ×%s" % [PROFILE.LABELS[k], str(int(roundf(p.get(k)))) if is_equal_approx(p.get(k), roundf(p.get(k))) else str(snappedf(p.get(k), 0.01))])
	parts.append("%s: %s" % [PROFILE.LABELS[&"event_variability"], p.event_variability.capitalize()])
	return p.description + "\n" + "   ·   ".join(parts)


func can_begin() -> bool:
	if mode == "daily":
		return not daily_spec.is_empty()
	return selected_difficulty != "" and (selected_archetype != "" or _archetypes == null or _archetypes.get_ids().is_empty())


func _refresh_begin() -> void:
	if begin_button:
		begin_button.disabled = not can_begin()


## Applies the choices and opens the game: the campaign set-up (Scenario), a
## fresh world from its seed, then the difficulty and archetype.
func begin() -> void:
	if not can_begin():
		return
	var gom := get_node_or_null(^"/root/GameOutcomeManager")
	if mode == "daily" and _scenario:
		var spec: Dictionary = _scenario.configure_daily(String(daily_spec.get("date", "")))
		if gom:
			gom.new_game(int(_scenario.world_seed))
		_scenario._apply_rules()
		_difficulty.set_difficulty(String(spec.difficulty))
		if _archetypes:
			_archetypes.set_archetype(String(spec.archetype))
	else:
		if _scenario:
			_scenario.configure(mode, seed_edit.text if seed_edit else "", selected_modifiers, custom_values() if mode == "custom" else {})
			if gom:
				gom.new_game(int(_scenario.world_seed))
			_scenario._apply_rules()
		_difficulty.set_difficulty(selected_difficulty)
		_apply_extra()
	var sm := get_node_or_null(^"/root/SaveManager")
	if sm:
		sm.arm_autosave(true)   # a real campaign: autosaves run (Step 394)
	get_tree().change_scene_to_file(GAME_SCENE)


## Step 382: the chosen archetype, applied to the fresh campaign.
func _apply_extra() -> void:
	if _archetypes:
		_archetypes.set_archetype(selected_archetype)
