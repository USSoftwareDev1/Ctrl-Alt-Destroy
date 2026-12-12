extends Control
## The workstation shell (Phase 23): presentation glue for the main screen,
## added to scenes/main.tscn as "Shell". It never touches the simulation
## except through the same controls the player has (pause, speed).
##
##   - the animated backdrop behind every panel, warming with urgency
##   - developer tools (debug buttons, tick counter) hidden unless enabled in
##     the settings
##   - navigation buttons in the shared NavButton style, with shortcut hints
##   - keyboard shortcuts (Step 442): Space pause/resume, 1/2/3 speed,
##     F1–F4 the four screens, Tab next screen, Esc the system menu
##   - the system menu (Esc): Resume, Save, Settings, Main menu, Exit; leaving
##     the campaign asks first (Step 452)
##   - the terminal filter bar (Step 441) and the notification centre
##     (Steps 439–440)

const T := preload("res://scripts/ui/design/ui_tokens.gd")
const M := preload("res://scripts/ui/design/ui_motion.gd")
const BACKDROP := preload("res://scripts/ui/components/backdrop.gd")
const CONFIRM := preload("res://scripts/ui/components/confirm_dialog.gd")
const SETTINGS := preload("res://scripts/ui/settings_panel.gd")
const CENTER := preload("res://scripts/ui/notification_center.gd")
const STATS := preload("res://scripts/ui/stats_history_panel.gd")
const GLOSSARY := preload("res://scripts/ui/glossary_panel.gd")
const MENU_SCENE := "res://scenes/main_menu.tscn"
const VIEWS := [&"WorldView", &"AILabView", &"SystemsView", &"IntelView"]
const NAV := {"WorldButton": ["WORLD", "F1"], "AILabButton": ["AI LAB", "F2"], "SystemsButton": ["SYSTEMS", "F3"], "IntelButton": ["INTEL", "F4"]}
const DEV_NODES := ["Header/DebugModifiersButton", "Header/TickDebugDisplay", "ResourceBar/DebugResourcesButton"]

var main: Control
var system_menu: Control
var filter_buttons: Array[Button] = []
var center: Control


func _ready() -> void:
	main = get_parent() as Control
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop()
	_nav()
	_terminal_filter()
	_notifications()
	_research_search()
	_intel_buttons()
	_glossary_tooltips(main)
	get_tree().node_added.connect(_on_node_added)
	_apply_developer()
	var ui := get_node_or_null(^"/root/UiSettings")
	if ui:
		ui.changed.connect(func(k, _v): if k == "developer": _apply_developer())


func _backdrop() -> void:
	var bg := main.get_node_or_null(^"Background")
	if bg == null or bg.has_node(^"Backdrop"):
		return
	var b := ColorRect.new()
	b.name = "Backdrop"
	b.set_script(BACKDROP)
	b.set("follow_urgency", true)
	bg.add_child(b)


func _nav() -> void:
	for n in NAV:
		var b := main.get_node_or_null(NodePath("NavBar/" + n)) as Button
		if b == null:
			continue
		b.theme_type_variation = &"NavButton"
		b.text = NAV[n][0]
		b.tooltip_text = "%s  (%s)" % [NAV[n][0].capitalize(), NAV[n][1]]


func _terminal_filter() -> void:
	var tp := main.get_node_or_null(^"TerminalPanel")
	if tp == null:
		return
	var row := HBoxContainer.new()
	row.name = "FilterBar"
	row.add_theme_constant_override(&"separation", 2)
	row.anchor_left = 1.0
	row.anchor_right = 1.0
	row.offset_left = -330
	row.offset_right = -12
	row.offset_top = 8
	row.offset_bottom = 34
	row.alignment = BoxContainer.ALIGNMENT_END
	tp.add_child(row)
	var group := ButtonGroup.new()
	for i in 3:
		var b := Button.new()
		b.name = ["FilterAll", "FilterImportant", "FilterCritical"][i]
		b.text = ["ALL", "▲ IMPORTANT", "◆ CRITICAL"][i]
		b.theme_type_variation = &"HeaderButton"
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.button_pressed = i == 0
		b.tooltip_text = ["Show every message", "Hide ordinary messages", "Show critical messages only"][i]
		b.pressed.connect(set_terminal_filter.bind(i))
		row.add_child(b)
		filter_buttons.append(b)


## Step 441: the terminal shows messages of this priority and above.
func set_terminal_filter(p: int) -> void:
	var feed := main.get_node_or_null(^"TerminalPanel/Feed")
	if feed and feed.has_method("set_min_priority"):
		feed.set_min_priority(p)
	if p < filter_buttons.size():
		filter_buttons[p].set_pressed_no_signal(true)


## Step 445/446: Campaign statistics and Glossary buttons on the Intel screen,
## under Event History.
func _intel_buttons() -> void:
	var intel := main.get_node_or_null(^"DisplayArea/IntelView")
	var ev := main.get_node_or_null(^"DisplayArea/IntelView/EventHistoryButton") as Control
	if intel == null or ev == null or intel.has_node(^"StatsButton"):
		return
	var y := ev.offset_bottom + 10
	for item in [["StatsButton", "Campaign Statistics", "Graphs of the whole campaign so far", open_stats], ["GlossaryButton", "Glossary", "Every game term explained", open_glossary]]:
		var b := Button.new()
		b.name = item[0]
		b.text = item[1]
		b.tooltip_text = item[2]
		b.offset_left = ev.offset_left
		b.offset_right = ev.offset_right
		b.offset_top = y
		b.offset_bottom = y + (ev.offset_bottom - ev.offset_top)
		b.pressed.connect(item[3])
		intel.add_child(b)
		y = b.offset_bottom + 10


func open_stats() -> void:
	if not main.has_node(^"StatsHistoryPanel"):
		STATS.open_in(main)


func open_glossary() -> void:
	if not main.has_node(^"GlossaryPanel"):
		GLOSSARY.open_in(main)


## Step 444: any label that names a game term explains it on hover.
func _glossary_tooltips(root: Node) -> void:
	for n in root.find_children("*", "Label", true, false):
		_tooltip_for(n)


func _on_node_added(n: Node) -> void:
	if n is Label and main and main.is_ancestor_of(n):
		_tooltip_for.call_deferred(n)


func _tooltip_for(l: Node) -> void:
	if not is_instance_valid(l) or not (l is Label) or l.tooltip_text != "":
		return
	var text := String(l.text).strip_edges().to_lower()
	if text == "" or text.length() > 60:
		return
	var best := ""
	for e in GLOSSARY.terms():
		var t := String(e.term).to_lower()
		if text.begins_with(t) and t.length() > best.length():
			best = String(e.term)
	if best != "":
		l.tooltip_text = "%s: %s" % [best, GLOSSARY.lookup(best)]
		if l.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			l.mouse_filter = Control.MOUSE_FILTER_PASS


## Step 443: the upgrade search under the AI Lab's panel buttons.
func _research_search() -> void:
	var lab := main.get_node_or_null(^"DisplayArea/AILabView")
	var diag := main.get_node_or_null(^"DisplayArea/AILabView/AIDiagnosticsButton") as Control
	if lab == null or lab.has_node(^"UpgradeSearch"):
		return
	var srch := VBoxContainer.new()
	srch.name = "UpgradeSearch"
	srch.set_script(load("res://scripts/ui/upgrade_search.gd"))
	srch.set("tree", lab.get_node_or_null(^"ResearchTree"))
	srch.set("tabs", lab.get_node_or_null(^"CategoryTabs"))
	if diag:
		srch.anchor_left = diag.anchor_left
		srch.anchor_right = diag.anchor_right
		srch.offset_left = diag.offset_left
		srch.offset_right = diag.offset_right
		srch.offset_top = diag.offset_bottom + 10
	lab.add_child(srch)


func _notifications() -> void:
	var area := main.get_node_or_null(^"DisplayArea")
	if area == null:
		return
	center = Control.new()
	center.name = "NotificationCenter"
	center.set_script(CENTER)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	area.add_child(center)


func _apply_developer() -> void:
	var ui := get_node_or_null(^"/root/UiSettings")
	var on: bool = ui == null or ui.developer() or (OS.get_cmdline_args().has("--script") and OS.get_environment("CAD_DEV") != "0")
	for p in DEV_NODES:
		var n := main.get_node_or_null(NodePath(p)) as CanvasItem
		if n:
			n.visible = on


# ---- Keyboard shortcuts (Step 442) ----------------------------------------------

## Same input phase as the other panels (_unhandled_input), and the shell is
## early in the tree, so open panels and popups handle Esc first.
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE and main.has_node(^"SystemMenu") and not main.has_node(^"ConfirmDialog") and not main.has_node(^"SettingsPanel"):
		close_system_menu()
		get_viewport().set_input_as_handled()
		return
	if _modal_open():
		return
	var k: int = event.keycode
	var clock := get_node_or_null(^"/root/SimClock")
	match k:
		KEY_SPACE:
			if clock and clock.has_method("toggle_paused"):
				clock.toggle_paused()
		KEY_1, KEY_2, KEY_3:
			if clock:
				var i := k - KEY_1
				if i < clock.speed_options.size():
					clock.set_speed(clock.speed_options[i])
		KEY_F1, KEY_F2, KEY_F3, KEY_F4:
			show_view(VIEWS[k - KEY_F1])
		KEY_TAB:
			var area := main.get_node_or_null(^"DisplayArea")
			if area:
				var i := VIEWS.find(area.current_view())
				show_view(VIEWS[(i + 1) % VIEWS.size()])
		KEY_ESCAPE:
			open_system_menu()
		_:
			return
	get_viewport().set_input_as_handled()


func show_view(v: StringName) -> void:
	var area := main.get_node_or_null(^"DisplayArea")
	if area and area.has_method("show_view"):
		area.show_view(v)


func _modal_open() -> bool:
	for n in ["SettingsPanel", "ConfirmDialog", "SystemMenu", "StatsHistoryPanel", "GlossaryPanel"]:
		if main.has_node(NodePath(n)):
			return true
	for n in ["AbilityConfirmPanel", "EventPopup", "DebugModifierInspector", "DebugResourcePanel"]:
		var c := main.get_node_or_null(NodePath(n)) as CanvasItem
		if c and c.visible:
			return true
	var choice := main.get_node_or_null(^"EventChoiceDialog") as CanvasItem
	var results := main.get_node_or_null(^"ResultsScreen") as CanvasItem
	return (choice != null and choice.visible) or (results != null and results.visible)


# ---- System menu (Esc) -----------------------------------------------------------

func open_system_menu() -> void:
	if main.has_node(^"SystemMenu"):
		return
	var clock := get_node_or_null(^"/root/SimClock")
	var was_paused: bool = clock.paused if clock else true
	if clock:
		clock.set_paused(true)
	system_menu = Control.new()
	system_menu.name = "SystemMenu"
	system_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	system_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	main.add_child(system_menu)
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.01, 0.02, 0.7)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	system_menu.add_child(shade)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"ModalPanel"
	panel.custom_minimum_size = Vector2(420, 0)
	system_menu.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 10)
	panel.add_child(v)
	v.add_child(T.label("SYSTEM", 22, T.TEXT_BRIGHT, "display_bold"))
	v.add_child(T.label("Simulation paused", 13, T.CYAN_DIM.lightened(0.3), "mono"))
	var close := func():
		if is_instance_valid(system_menu):
			system_menu.queue_free()
		if clock:
			clock.set_paused(was_paused)
	var add := func(label: String, cb: Callable, variation: StringName = &""):
		var b := Button.new()
		b.text = label
		b.theme_type_variation = variation
		b.custom_minimum_size = Vector2(0, 46)
		b.pressed.connect(cb)
		v.add_child(b)
		return b
	add.call("Resume", close)
	var sm := get_node_or_null(^"/root/SaveManager")
	var save_b: Button = add.call("Save game", func():
		if sm:
			sm.save_manual()
		close.call())
	save_b.disabled = sm == null or (sm.has_method("can_save") and not sm.can_save())
	add.call("Settings", func(): SETTINGS.open_in(main))
	add.call("Campaign statistics", func(): close.call(); open_stats())
	add.call("Glossary", func(): close.call(); open_glossary())
	add.call("Main menu", func():
		CONFIRM.ask(main, "Leave the workstation?", "Return to the main menu. The campaign stays in memory: Continue picks it up again. Progress since your last save is lost if you start another campaign or quit.", "Main menu", func(): get_tree().change_scene_to_file(MENU_SCENE), false))
	add.call("Exit to desktop", func():
		CONFIRM.ask(main, "Abandon this campaign?", "Quit the game now. Anything since your last save will be lost.", "Exit", func(): get_tree().quit()), &"DangerButton")
	(func(): panel.position = ((system_menu.size - panel.size) / 2.0).round()).call_deferred()
	M.fade_in(system_menu, M.FAST)
	system_menu.gui_input.connect(func(_e): pass)
	system_menu.set_meta("close", close)


func close_system_menu() -> void:
	if is_instance_valid(system_menu) and system_menu.has_meta("close"):
		system_menu.get_meta("close").call()
