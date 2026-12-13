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
	_research_lab()
	_intel_buttons()
	_systems()
	_intel_cards()
	_intel_visual()
	_map_legend()
	_empty_target()
	_instability()
	_tutorial.call_deferred()   # main is still adding its children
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


# ---- Systems screen (Phase 23 second pass) -----------------------------------

const STATUS_KEYS := [["Operational", Color(0.16, 0.76, 0.66)], ["Strained", Color(1.0, 0.71, 0.28)], ["Critical", Color(1.0, 0.33, 0.37)], ["Collapsed", Color(0.62, 0.12, 0.18)]]

func _systems() -> void:
	var sv := main.get_node_or_null(^"DisplayArea/SystemsView") as Control
	var grid := main.get_node_or_null(^"DisplayArea/SystemsView/SectorBars") as GridContainer
	if sv == null or grid == null or sv.has_node(^"SystemsHeader"):
		return
	grid.columns = 6
	grid.offset_left = 40
	grid.offset_right = -40
	grid.offset_top = 84
	var head := T.caption("◢ Infrastructure grid", T.CYAN)
	head.name = "SystemsHeader"
	head.position = Vector2(26, 22)
	sv.add_child(head)
	var ctx := T.label("", 13, T.TEXT_DIM, "tech")
	ctx.name = "SystemsContext"
	ctx.position = Vector2(26, 44)
	sv.add_child(ctx)
	var keys := HBoxContainer.new()
	keys.name = "StatusKey"
	keys.add_theme_constant_override(&"separation", 18)
	keys.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	keys.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	keys.offset_top = 24
	keys.offset_right = -26
	keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in STATUS_KEYS:
		var sw := ColorRect.new()
		sw.color = k[1]
		sw.custom_minimum_size = Vector2(10, 10)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		keys.add_child(sw)
		var kl := T.label(String(k[0]).to_upper(), 12, T.TEXT_DIM, "tech")
		keys.add_child(kl)
	sv.add_child(keys)
	var map := main.get_node_or_null(^"DisplayArea/WorldView/WorldMap")
	var update_ctx := func(_id = ""):
		var id: String = map.selected_region_id if map else ""
		var data = map.get_data() if map and map.has_method("get_data") else null
		ctx.text = "WORLD AVERAGE  //  SELECT A COUNTRY ON THE MAP TO INSPECT IT" if id == "" or data == null or not data.has_region(id) else "TARGET  //  " + String(data.get_region(id).name).to_upper()
	update_ctx.call()
	if map and map.has_signal("region_selected"):
		map.region_selected.connect(update_ctx)
	# third pass: the Ability Deck (grouped visual cards) replaces the drop-down
	var deck := preload("res://scripts/ui/components/ability_deck.gd").new()
	deck.name = "AbilityDeck"
	deck.selector = sv.get_node_or_null(^"AbilitySelector")
	deck.button = sv.get_node_or_null(^"ActivateAbilityButton") as Control
	deck.target_selector = sv.get_node_or_null(^"AbilityTargetSelector") as Control
	deck.history = sv.get_node_or_null(^"AbilityHistory") as Control
	deck.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	deck.offset_left = 12
	deck.offset_right = -12
	deck.offset_top = -404
	deck.offset_bottom = -12
	sv.add_child(deck)
	sv.move_child(deck, 0)
	if deck.selector is Control:
		(deck.selector as Control).visible = false   # the deck drives it now
	if deck.button:
		deck.button.theme_type_variation = &"BigButton"
	var hist := deck.history
	if hist:
		(func():   # after the history built itself: the deck's caption names it
			var tl = hist.get("title_label")
			if tl is Label:
				tl.visible = false).call_deferred()


## AI Lab (third pass): a holographic research-table backdrop and the
## category briefing on the left; the tree moves right of it.
func _research_lab() -> void:
	var lab := main.get_node_or_null(^"DisplayArea/AILabView") as Control
	var tree := main.get_node_or_null(^"DisplayArea/AILabView/ResearchTree") as Control
	if lab == null or tree == null or lab.has_node(^"LabBackdrop"):
		return
	var bd := ColorRect.new()
	bd.name = "LabBackdrop"
	bd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bd.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bd.offset_left = 3
	bd.offset_top = 3
	bd.offset_right = -3
	bd.offset_bottom = -3
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/ui/fx/research_backdrop.gdshader")
	mat.set_shader_parameter(&"accent", T.CYAN)
	var b := T.BG_DEEP
	b.a = 1.0
	mat.set_shader_parameter(&"base", b)
	mat.set_shader_parameter(&"focus", Vector2(0.56, 0.5))
	var ui := get_node_or_null(^"/root/UiSettings")
	if ui and ui.reduced_motion():
		mat.set_shader_parameter(&"time_scale", 0.0)
	bd.material = mat
	lab.add_child(bd)
	lab.move_child(bd, 0)
	var brief := preload("res://scripts/ui/components/category_brief.gd").new()
	brief.name = "CategoryBrief"
	brief.tree = tree
	brief.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	brief.offset_left = 24
	brief.offset_top = 64
	brief.offset_right = 24 + 400
	brief.offset_bottom = -24
	lab.add_child(brief)
	lab.move_child(brief, 1)
	tree.offset_left = 24 + 400 + 16
	tree.offset_right = -264


## Phase 24: the tutorial card and highlight, and the achievement banner,
## above the panels but below event popups, choices and the results screen.
func _tutorial() -> void:
	if main.has_node(^"TutorialOverlay"):
		return
	var o := Control.new()
	o.name = "TutorialOverlay"
	o.set_script(preload("res://scripts/ui/tutorial_overlay.gd"))
	main.add_child(o)
	var toast := PanelContainer.new()
	toast.set_script(preload("res://scripts/ui/achievement_toast.gd"))
	main.add_child(toast)
	var popup := main.get_node_or_null(^"EventPopup")
	if popup:
		main.move_child(o, popup.get_index())
		main.move_child(toast, popup.get_index())


## The AI's instability over the whole display (Volatility, malfunctions).
func _instability() -> void:
	if main.has_node(^"InstabilityFX"):
		return
	var fx := preload("res://scripts/ui/components/ai_instability_fx.gd").new()
	fx.name = "InstabilityFX"
	fx.shake_target = main.get_node_or_null(^"DisplayArea") as Control
	main.add_child.call_deferred(fx)


## Info panel: the empty "no target" state.
func _empty_target() -> void:
	var ip := main.get_node_or_null(^"InfoPanel") as Control
	if ip == null or ip.has_node(^"EmptyTarget"):
		return
	var e := preload("res://scripts/ui/components/empty_target.gd").new()
	e.name = "EmptyTarget"
	e.map = main.get_node_or_null(^"DisplayArea/WorldView/WorldMap")
	e.hide_when = ip.get_node_or_null(^"UpgradeDetails")
	e.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ip.add_child(e)
	ip.move_child(e, 0)


## World screen: the overlay colour key in the map's bottom-right corner.
func _map_legend() -> void:
	var wv := main.get_node_or_null(^"DisplayArea/WorldView") as Control
	var map := main.get_node_or_null(^"DisplayArea/WorldView/WorldMap") as Control
	if wv == null or map == null or wv.has_node(^"MapLegend"):
		return
	var lg := preload("res://scripts/ui/components/map_legend.gd").new()
	lg.name = "MapLegend"
	lg.map = map
	lg.anchor_left = 1.0
	lg.anchor_right = 1.0
	lg.anchor_top = 1.0
	lg.anchor_bottom = 1.0
	lg.offset_left = -296
	lg.offset_right = -26
	lg.offset_top = -78
	lg.offset_bottom = -24
	wv.add_child(lg)
	wv.move_child(lg, map.get_index() + 1)


## Intel screen: each threat meter sits on its own sunken card with a stripe
## in the meter's colour (Phase 23 second pass).
func _intel_cards() -> void:
	var iv := main.get_node_or_null(^"DisplayArea/IntelView") as Control
	if iv == null or iv.has_node(^"AwarenessDisplayCard"):
		return
	for n in [["AwarenessDisplay", UiTokens.AMBER], ["TraceMeter", UiTokens.RED], ["ResearchMeter", Color(0.38, 0.66, 0.96)]]:
		var m := iv.get_node_or_null(NodePath(n[0])) as Control
		if m == null:
			continue
		var card := Panel.new()
		card.name = n[0] + "Card"
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.offset_left = m.offset_left - 12
		card.offset_top = m.offset_top - 12
		card.offset_right = m.offset_right + 12
		card.offset_bottom = m.offset_bottom + 2
		card.add_theme_stylebox_override(&"panel", T.box(T.PANEL_SUNKEN, T.LINE, 1, T.CUT, 0))
		var stripe := ColorRect.new()
		stripe.color = n[1]
		stripe.position = Vector2(0, 10)
		stripe.size = Vector2(3, card.offset_bottom - card.offset_top - 20)
		card.add_child(stripe)
		iv.add_child(card)
		iv.move_child(card, 0)


## Intel, visual-first pass: three threat dials replace the bar cards and a
## threat board replaces the written report (kept behind a Details toggle).
func _intel_visual() -> void:
	var iv := main.get_node_or_null(^"DisplayArea/IntelView") as Control
	if iv == null or iv.has_node(^"ThreatDials"):
		return
	var dials := preload("res://scripts/ui/components/threat_dials.gd").new()
	dials.name = "ThreatDials"
	dials.position = Vector2(24, 24)
	dials.size = Vector2(480, 436)
	iv.add_child(dials)
	# the old meters stay live (tools, tests) but invisible under the dials
	for n in ["AwarenessDisplay", "TraceMeter", "ResearchMeter"]:
		for nm in [n, n + "Card"]:
			var c := iv.get_node_or_null(NodePath(nm)) as Control
			if c:
				c.modulate.a = 0.0
				c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	iv.move_child(dials, iv.get_child_count() - 1)
	var report := iv.get_node_or_null(^"IntelReport") as Control
	if report == null:
		return
	var board := preload("res://scripts/ui/components/threat_board.gd").new()
	board.name = "ThreatBoard"
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	board.offset_left = report.offset_left
	board.offset_top = report.offset_top
	board.offset_right = report.offset_right
	board.offset_bottom = report.offset_bottom
	iv.add_child(board)   # drawn over the written report, which stays live beneath
	var toggle := Button.new()
	toggle.name = "IntelDetailsToggle"
	toggle.text = "DETAILS"
	toggle.toggle_mode = true
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.theme_type_variation = &"HeaderButton"
	toggle.tooltip_text = "Show the full written intelligence report"
	toggle.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	toggle.offset_left = -150
	toggle.offset_right = -40
	toggle.offset_top = 36
	toggle.offset_bottom = 66
	iv.add_child(toggle)
	toggle.toggled.connect(func(on):
		board.visible = not on
		toggle.text = "BOARD" if on else "DETAILS")


func _bay(parent: Control, n: String, title: String, left: float, right: float, top: float) -> Panel:
	var p := Panel.new()
	p.name = n
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.anchor_left = 0.0 if left >= 0 else 1.0
	p.anchor_right = 0.0 if right >= 0 else 1.0
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	p.offset_left = left
	p.offset_right = right
	p.offset_top = top
	p.offset_bottom = -12
	p.add_theme_stylebox_override(&"panel", T.box(T.PANEL_SUNKEN, T.LINE, 1, T.CUT, 0))
	var c := T.caption(title, T.CYAN)
	c.position = Vector2(14, 12)
	p.add_child(c)
	parent.add_child(p)
	return p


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
