extends Control
## The load-game screen (Step 393): every save in the save folder, newest
## first, with its summary (kind, day, difficulty, archetype, starting country,
## when it was saved). Each is validated before it is offered (Step 396); a
## damaged or incompatible save is shown with the reason and can't be loaded.

const GAME_SCENE := "res://scenes/main.tscn"
const MENU_SCENE := "res://scenes/main_menu.tscn"

var list: VBoxContainer
var detail_label: Label
var load_button: Button
var back_button: Button
var entries: Array = []          # SaveManager.inspect results, newest first
var selected := -1
var row_buttons: Array = []

var _sm: Node


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sm = get_node_or_null(^"/root/SaveManager")
	var bg := preload("res://scripts/ui/components/backdrop.gd").new()
	bg.name = "Backdrop"
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [&"margin_left", &"margin_right"]:
		margin.add_theme_constant_override(side, 160)
	for side in [&"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, 56)
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 16)
	margin.add_child(box)
	box.add_child(UiTokens.caption("◢ Extinction OS  //  Saved campaigns", UiTokens.CYAN))
	var title := UiTokens.label("LOAD GAME", 46, UiTokens.TEXT_BRIGHT, "display_bold")
	title.text = "LOAD GAME"
	UiTokens.glow(title, UiTokens.CYAN, 0.25)
	box.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	list = VBoxContainer.new()
	list.name = "SaveList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override(&"separation", 6)
	scroll.add_child(list)
	detail_label = Label.new()
	detail_label.name = "Detail"
	detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(detail_label)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override(&"separation", 20)
	box.add_child(buttons)
	back_button = _button(buttons, "BackButton", "Back")
	back_button.pressed.connect(func(): get_tree().change_scene_to_file(MENU_SCENE))
	load_button = _button(buttons, "LoadButton", "Load")
	load_button.pressed.connect(load_selected)
	refresh()


func _button(parent: Control, n: String, label: String) -> Button:
	var b := Button.new()
	b.name = n
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(220, 52)
	parent.add_child(b)
	return b


## Re-reads the save folder.
func refresh() -> void:
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	row_buttons.clear()
	entries = []
	selected = -1
	if _sm:
		var files := []
		var dir := DirAccess.open(_sm.save_dir)
		if dir:
			for f in dir.get_files():
				if f.get_extension() == _sm.EXTENSION:
					var path: String = _sm.save_dir.path_join(f)
					files.append([FileAccess.get_modified_time(path), path])
		files.sort_custom(func(a, b): return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
		for f in files:
			entries.append(_sm.inspect(f[1]))
	if entries.is_empty():
		var l := Label.new()
		l.text = "No saved games yet."
		list.add_child(l)
	var group := ButtonGroup.new()
	for i in entries.size():
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 44
		b.text = row_text(entries[i])
		if not entries[i].ok:
			b.add_theme_color_override(&"font_color", Color(0.937, 0.325, 0.314))
		b.pressed.connect(select.bind(i))
		list.add_child(b)
		row_buttons.append(b)
	detail_label.text = ""
	load_button.disabled = true


## "AUTOSAVE   Day 31, Hour 00   Brutal · Chaos · South Asia   saved 2026-12-11 14:02"
static func row_text(e: Dictionary) -> String:
	var h: Dictionary = e.header
	var s: Dictionary = h.get("summary", {})
	if s.is_empty():
		return String(e.path).get_file() if e.ok else "%s   — CAN'T LOAD: %s" % [String(e.path).get_file(), e.problems[0] if not e.problems.is_empty() else "no summary"]
	var parts := PackedStringArray([String(s.get("difficulty", "")).capitalize(), String(s.get("archetype", "")).capitalize(), String(s.get("country", ""))])
	parts = PackedStringArray(Array(parts).filter(func(x): return x != ""))
	var t := "%s   %s   %s   saved %s" % [String(h.get("kind", "manual")).to_upper(), String(s.get("time", "")), " · ".join(parts), String(h.get("saved_at", "")).replace("T", " ").substr(0, 16)]
	if String(s.get("outcome", "")) != "":
		t += "   (ended: %s)" % s.outcome
	if not e.ok:
		t += "   — CAN'T LOAD"
	return t


func select(i: int) -> void:
	if i < 0 or i >= entries.size():
		return
	selected = i
	row_buttons[i].button_pressed = true
	var e: Dictionary = entries[i]
	detail_label.text = String(e.path).get_file() + ("" if e.ok else "\nCan't load: " + "; ".join(e.problems))
	load_button.disabled = not e.ok


## Loads the selected save and opens the game (paused).
func load_selected() -> bool:
	if selected < 0 or not entries[selected].ok:
		return false
	var r: Dictionary = _sm.load_from(String(entries[selected].path))
	if not r.ok:
		detail_label.text = "Can't load: " + "; ".join(r.problems)
		return false
	get_tree().change_scene_to_file(GAME_SCENE)
	return true
