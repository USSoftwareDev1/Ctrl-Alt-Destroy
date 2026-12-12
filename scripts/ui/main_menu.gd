extends Control
## The main menu (Step 367): the title, New game, Load game (Step 393), Audio (Step 430) and Quit. Since Phase 19 the
## game starts here; New game opens the new-game screen (difficulty, Step 373).
## A foundation for the menus batch (Steps 443–452), which extends it.

const NEW_GAME_SCENE := "res://scenes/new_game.tscn"
const LOAD_GAME_SCENE := "res://scenes/load_game.tscn"
## Phase 21: the hidden developer screen (Ctrl+Shift+L on this menu).
const SIM_LAB_SCENE := "res://scenes/sim_lab.tscn"

var new_game_button: Button
var load_game_button: Button
var quit_button: Button
var audio_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.035, 0.04)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override(&"separation", 22)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	var title := Label.new()
	title.name = "Title"
	title.text = "EXTINCTION OS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 72)
	title.add_theme_color_override(&"font_color", Color(0.3, 0.82, 0.52))
	box.add_child(title)
	var sub := Label.new()
	sub.text = "A fictional simulation"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override(&"font_color", Color(0.55, 0.62, 0.68))
	box.add_child(sub)
	new_game_button = _button(box, "NewGameButton", "New game")
	new_game_button.pressed.connect(start_new_game)
	load_game_button = _button(box, "LoadGameButton", "Load game")
	load_game_button.pressed.connect(func(): get_tree().change_scene_to_file(LOAD_GAME_SCENE))
	audio_button = _button(box, "AudioButton", "Audio")
	audio_button.pressed.connect(open_audio_settings)
	quit_button = _button(box, "QuitButton", "Quit")
	quit_button.pressed.connect(func(): get_tree().quit())


func _button(parent: Control, n: String, label: String) -> Button:
	var b := Button.new()
	b.name = n
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(280, 56)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(b)
	return b


## Opens the new-game screen for a fresh campaign (resetting first if a
## finished campaign is still loaded).
func start_new_game() -> void:
	var gom := get_node_or_null(^"/root/GameOutcomeManager")
	if gom and gom.is_over():
		gom.new_game()
	get_tree().change_scene_to_file(NEW_GAME_SCENE)


## Phase 22 (Step 430): the audio settings over the menu.
func open_audio_settings() -> void:
	if not has_node(^"AudioSettings"):
		load("res://scripts/ui/audio_settings_panel.gd").open_in(self)


## Ctrl+Shift+L opens the Simulation Laboratory (developer only; no button).
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_L and event.ctrl_pressed and event.shift_pressed:
		get_viewport().set_input_as_handled()
		open_lab()


func open_lab() -> void:
	get_tree().change_scene_to_file(SIM_LAB_SCENE)
