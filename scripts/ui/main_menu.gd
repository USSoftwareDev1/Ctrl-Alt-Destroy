extends Control
## The main menu (Step 367; redesigned in Phase 23, Step 451): the
## CTRL - ALT - DESTROY wordmark, a slowly turning holographic globe, and
## Continue, New Game, Load Game, Records (Phase 24), Settings and Exit. Continue resumes the
## campaign still running in memory, or else loads the most recent save that
## hasn't ended. Ctrl+Shift+L still opens the hidden Simulation Laboratory.

const NEW_GAME_SCENE := "res://scenes/new_game.tscn"
const LOAD_GAME_SCENE := "res://scenes/load_game.tscn"
## Phase 24: campaign history and achievements.
const RECORDS_SCENE := "res://scenes/records.tscn"
const GAME_SCENE := "res://scenes/main.tscn"
## Phase 21: the hidden developer screen (Ctrl+Shift+L on this menu).
const SIM_LAB_SCENE := "res://scenes/sim_lab.tscn"
const T := preload("res://scripts/ui/design/ui_tokens.gd")
const M := preload("res://scripts/ui/design/ui_motion.gd")
const BACKDROP := preload("res://scripts/ui/components/backdrop.gd")
const LOGO := preload("res://scripts/ui/components/title_logo.gd")
const GLOBE := preload("res://scripts/ui/components/holo_globe.gd")
const ITEM := preload("res://scripts/ui/components/menu_item.gd")
const SETTINGS := preload("res://scripts/ui/settings_panel.gd")

var continue_button: Button
var new_game_button: Button
var load_game_button: Button
var records_button: Button
var settings_button: Button
var quit_button: Button
var logo: Control
var globe: ColorRect
## What Continue will do: "resume" (campaign in memory), "load" (latest
## save) or "" (nothing to continue).
var continue_mode := ""
var continue_path := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_script(BACKDROP)
	add_child(bg)
	globe = ColorRect.new()
	globe.set_script(GLOBE)
	globe.name = "Globe"
	add_child(globe)
	_layout_globe.call_deferred()
	var col := VBoxContainer.new()
	col.name = "Column"
	col.add_theme_constant_override(&"separation", 0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.anchor_bottom = 1.0
	col.offset_left = 140
	col.offset_right = 900
	add_child(col)
	col.add_child(T.label("◢  EXTINCTION OS  //  RESTRICTED BUILD 0.23", 13, T.CYAN_DIM.lightened(0.35), "mono"))
	_gap(col, 18)
	logo = Control.new()
	logo.set_script(LOGO)
	logo.set("size_px", 58)
	logo.name = "Logo"
	col.add_child(logo)
	_gap(col, 18)
	col.add_child(T.label("Steal the machine. End the world. Don't get caught.", 20, T.TEXT_DIM, "ui_medium"))
	_gap(col, 56)
	_resolve_continue()
	continue_button = _item(col, "ContinueButton", "01", "Continue", _continue_hint())
	continue_button.pressed.connect(continue_campaign)
	new_game_button = _item(col, "NewGameButton", "02", "New Game", "Standard, custom scenario or the daily challenge")
	new_game_button.pressed.connect(start_new_game)
	load_game_button = _item(col, "LoadGameButton", "03", "Load Game", "Resume a saved campaign")
	load_game_button.pressed.connect(func(): get_tree().change_scene_to_file(LOAD_GAME_SCENE))
	records_button = _item(col, "RecordsButton", "04", "Records", "Campaign history and achievements")
	records_button.pressed.connect(func(): get_tree().change_scene_to_file(RECORDS_SCENE))
	settings_button = _item(col, "SettingsButton", "05", "Settings", "Display, accessibility, audio and tutorial")
	settings_button.pressed.connect(open_settings)
	quit_button = _item(col, "QuitButton", "06", "Exit", "Close the workstation")
	quit_button.pressed.connect(func(): get_tree().quit())
	if continue_mode == "":
		continue_button.set_disabled_state(true)
	var foot := T.label("A FICTIONAL SIMULATION  ·  NO REAL COUNTRY, AGENCY OR PERSON IS DEPICTED", 11, T.TEXT_MUTED, "mono")
	foot.anchor_top = 1.0
	foot.anchor_bottom = 1.0
	foot.offset_left = 140
	foot.offset_top = -52
	add_child(foot)
	var warn := T.label("UNAUTHORIZED ACCESS IS MONITORED. PROBABLY.", 11, Color(T.AMBER.r, T.AMBER.g, T.AMBER.b, 0.55), "mono")
	warn.anchor_left = 1.0
	warn.anchor_right = 1.0
	warn.anchor_top = 1.0
	warn.anchor_bottom = 1.0
	warn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	warn.offset_right = -140
	warn.offset_left = -140 - warn.get_combined_minimum_size().x
	warn.offset_top = -52
	add_child(warn)
	_intro()


func _gap(parent: Control, h: int) -> void:
	var g := Control.new()
	g.custom_minimum_size = Vector2(0, h)
	parent.add_child(g)


func _item(parent: Control, n: String, idx: String, label: String, hint: String) -> Button:
	var b := Button.new()
	b.set_script(ITEM)
	b.name = n
	b.text = label
	b.set("index", idx)
	b.set("hint", hint)
	parent.add_child(b)
	return b


func _layout_globe() -> void:
	var s := minf(size.x * 0.56, size.y) * 1.0
	globe.size = Vector2(s, s)
	globe.position = Vector2(size.x * 0.72 - s / 2.0, size.y * 0.5 - s / 2.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and globe:
		_layout_globe()


func _intro() -> void:
	if logo.has_method("play_reveal"):
		logo.play_reveal(0.9)
	var i := 0
	for c in get_node("Column").get_children():
		if c is Button:
			c.modulate.a = 0.0
			var tw := M.tween(c)
			tw.tween_interval(M.dur(0.35 + i * 0.06))
			tw.tween_property(c, "modulate:a", 1.0, M.dur(M.STANDARD))
			i += 1
	M.fade_in(globe, M.SLOW * 2.0)


## Works out what Continue does.
func _resolve_continue() -> void:
	continue_mode = ""
	continue_path = ""
	var gom := get_node_or_null(^"/root/GameOutcomeManager")
	var clock := get_node_or_null(^"/root/SimClock")
	var player := get_node_or_null(^"/root/Player")
	if gom and clock and player and not gom.is_over() and clock.get_total_hours() > 0 and _has_start(player):
		continue_mode = "resume"
		return
	var sm := get_node_or_null(^"/root/SaveManager")
	if sm == null:
		return
	var dir := DirAccess.open(sm.save_dir)
	if dir == null:
		return
	var best_t := -1
	for f in dir.get_files():
		if f.get_extension() != sm.EXTENSION:
			continue
		var path: String = sm.save_dir.path_join(f)
		var t := FileAccess.get_modified_time(path)
		if t <= best_t:
			continue
		var info: Dictionary = sm.inspect(path)
		if info.get("ok", false) and String(info.get("header", {}).get("summary", {}).get("outcome", "")) == "":
			best_t = t
			continue_path = path
	if continue_path != "":
		continue_mode = "load"


static func _has_start(player: Node) -> bool:
	if player.has_method("has_starting_country"):
		return player.has_starting_country()
	return "starting_country_id" in player and String(player.starting_country_id) != ""


func _continue_hint() -> String:
	match continue_mode:
		"resume": return "Return to the campaign in progress"
		"load": return "Load the most recent save"
	return "No campaign to continue"


func continue_campaign() -> void:
	match continue_mode:
		"resume":
			get_tree().change_scene_to_file(GAME_SCENE)
		"load":
			var r: Dictionary = get_node("/root/SaveManager").load_from(continue_path)
			if r.get("ok", false):
				get_tree().change_scene_to_file(GAME_SCENE)


## Opens the new-game screen for a fresh campaign (resetting first if a
## finished campaign is still loaded).
func start_new_game() -> void:
	# Step 452: starting over abandons a campaign still running in memory
	if continue_mode == "resume" and not has_node(^"ConfirmDialog"):
		load("res://scripts/ui/components/confirm_dialog.gd").ask(self, "Abandon the current campaign?", "A campaign is still running. Starting a new one discards it; anything since your last save is lost.", "Abandon and start new", _start_new_game_now)
		return
	_start_new_game_now()


func _start_new_game_now() -> void:
	var gom := get_node_or_null(^"/root/GameOutcomeManager")
	if gom and gom.is_over():
		gom.new_game()
	get_tree().change_scene_to_file(NEW_GAME_SCENE)


## Phase 23 (Step 450): the settings menu over the main menu.
func open_settings() -> void:
	if not has_node(^"SettingsPanel"):
		SETTINGS.open_in(self)


## Kept for Phase 22 callers: the settings, on the audio tab.
func open_audio_settings() -> void:
	open_settings()
	var p := get_node_or_null(^"SettingsPanel")
	if p:
		p.tabs.current_tab = 2


## Ctrl+Shift+L opens the Simulation Laboratory (developer only; no button).
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_L and event.ctrl_pressed and event.shift_pressed:
		get_viewport().set_input_as_handled()
		open_lab()


func open_lab() -> void:
	get_tree().change_scene_to_file(SIM_LAB_SCENE)
