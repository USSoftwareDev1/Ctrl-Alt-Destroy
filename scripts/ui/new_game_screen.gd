extends Control
## The new-game screen (Phase 19): choose the campaign's difficulty (Step 373)
## and the AI's starting archetype (Step 382, with its description and icon,
## Step 383) before the game begins, i.e. before choosing a starting country. Reached from the main menu and the results screen;
## Begin opens the game, where the player then chooses a starting country.

const GAME_SCENE := "res://scenes/main.tscn"
const MENU_SCENE := "res://scenes/main_menu.tscn"
const PROFILE := preload("res://scripts/simulation/difficulty_profile.gd")
const ICON := preload("res://scripts/ui/archetype_icon.gd")

var difficulty_buttons := {}     # id -> Button
var difficulty_detail: Label
var begin_button: Button
var back_button: Button
var selected_difficulty := ""
var archetype_buttons := {}      # id -> Button
var archetype_detail: Label
var selected_archetype := ""
var content: VBoxContainer

var _difficulty: Node
var _archetypes: Node


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_difficulty = get_node_or_null(^"/root/Difficulty")
	_archetypes = get_node_or_null(^"/root/Archetypes")
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.035, 0.04)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in [&"margin_left", &"margin_right"]:
		margin.add_theme_constant_override(side, 160)
	for side in [&"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, 56)
	scroll.add_child(margin)
	content = VBoxContainer.new()
	content.add_theme_constant_override(&"separation", 18)
	margin.add_child(content)
	var title := Label.new()
	title.text = "NEW CAMPAIGN"
	title.add_theme_font_size_override(&"font_size", 48)
	title.add_theme_color_override(&"font_color", Color(0.3, 0.82, 0.52))
	content.add_child(title)
	_section("DIFFICULTY")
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
		b.custom_minimum_size = Vector2(200, 56)
		b.tooltip_text = p.description
		b.pressed.connect(choose_difficulty.bind(id))
		row.add_child(b)
		difficulty_buttons[id] = b
	difficulty_detail = Label.new()
	difficulty_detail.name = "DifficultyDetail"
	difficulty_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(difficulty_detail)
	_build_extra()
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override(&"separation", 20)
	content.add_child(buttons)
	back_button = _button(buttons, "BackButton", "Back")
	back_button.pressed.connect(func(): get_tree().change_scene_to_file(MENU_SCENE))
	begin_button = _button(buttons, "BeginButton", "Begin")
	begin_button.pressed.connect(begin)
	choose_difficulty(_difficulty.current_id if _difficulty else "")
	_refresh_begin()


## Step 382: the archetype cards (icon, name, tagline, description).
func _build_extra() -> void:
	_section("AI ARCHETYPE")
	var row := HBoxContainer.new()
	row.name = "ArchetypeRow"
	row.add_theme_constant_override(&"separation", 16)
	content.add_child(row)
	var group := ButtonGroup.new()
	for id in (_archetypes.get_ids() if _archetypes else PackedStringArray()):
		var a = _archetypes.get_definition(id)
		var b := Button.new()
		b.name = "Archetype_" + id
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(250, 250)
		b.tooltip_text = a.description
		b.pressed.connect(choose_archetype.bind(id))
		var box := VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
		b.add_child(box)
		var icon = ICON.new()
		icon.name = "Icon"
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon.set_icon(a.icon)
		box.add_child(icon)
		var nm := Label.new()
		nm.text = a.name.to_upper()
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.add_theme_font_size_override(&"font_size", 22)
		nm.add_theme_color_override(&"font_color", icon.color)
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(nm)
		var tg := Label.new()
		tg.text = a.tagline
		tg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(tg)
		row.add_child(b)
		archetype_buttons[id] = b
	archetype_detail = Label.new()
	archetype_detail.name = "ArchetypeDetail"
	archetype_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	archetype_detail.text = "Choose the AI's archetype."
	content.add_child(archetype_detail)


func choose_archetype(id: String) -> void:
	var a = _archetypes.get_definition(id) if _archetypes else null
	if a == null:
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


func _section(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", 20)
	l.add_theme_color_override(&"font_color", Color(0.55, 0.62, 0.68))
	content.add_child(l)


func _button(parent: Control, n: String, label: String) -> Button:
	var b := Button.new()
	b.name = n
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(220, 52)
	parent.add_child(b)
	return b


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
	return selected_difficulty != "" and (selected_archetype != "" or _archetypes == null or _archetypes.get_ids().is_empty())


func _refresh_begin() -> void:
	if begin_button:
		begin_button.disabled = not can_begin()


## Applies the choices and opens the game.
func begin() -> void:
	if not can_begin():
		return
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
