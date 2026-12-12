extends Control
## A modal confirmation (Phase 23, Step 452): a dim backdrop, a cut-corner
## panel with a title, an explanation and two buttons. Escape cancels.
## ConfirmDialog.ask(parent, title, text, confirm_label, on_confirm, danger)

const T := preload("res://scripts/ui/design/ui_tokens.gd")
const M := preload("res://scripts/ui/design/ui_motion.gd")
const SELF_PATH := "res://scripts/ui/components/confirm_dialog.gd"

signal answered(confirmed: bool)

var title_text := ""
var body_text := ""
var confirm_label := "Confirm"
var danger := true
var on_confirm: Callable
var confirm_button: Button
var cancel_button: Button


static func ask(parent: Node, title: String, text: String, confirm: String, callback: Callable, is_danger := true) -> Control:
	var d: Control = load(SELF_PATH).new()
	d.name = "ConfirmDialog"
	d.title_text = title
	d.body_text = text
	d.confirm_label = confirm
	d.on_confirm = callback
	d.danger = is_danger
	parent.add_child(d)
	return d


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.01, 0.02, 0.75)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"ModalPanel"
	panel.custom_minimum_size = Vector2(560, 0)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 14)
	panel.add_child(v)
	var accent := T.RED if danger else T.CYAN
	var head := T.label(("▲  " if danger else "◢  ") + title_text.to_upper(), 20, accent, "display_bold")
	v.add_child(head)
	var body := T.label(body_text, 16, T.TEXT, "ui_medium")
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(500, 0)
	v.add_child(body)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override(&"separation", 12)
	v.add_child(row)
	cancel_button = Button.new()
	cancel_button.name = "CancelButton"
	cancel_button.text = "Cancel"
	cancel_button.custom_minimum_size = Vector2(150, 0)
	cancel_button.pressed.connect(_answer.bind(false))
	row.add_child(cancel_button)
	confirm_button = Button.new()
	confirm_button.name = "ConfirmButton"
	confirm_button.text = confirm_label
	confirm_button.theme_type_variation = &"DangerButton" if danger else &""
	confirm_button.custom_minimum_size = Vector2(190, 0)
	confirm_button.pressed.connect(_answer.bind(true))
	row.add_child(confirm_button)
	(func(): panel.position = ((size - panel.size) / 2.0).round()).call_deferred()
	M.fade_in(self, M.FAST)
	cancel_button.grab_focus.call_deferred()


func _answer(yes: bool) -> void:
	answered.emit(yes)
	queue_free()
	if yes and on_confirm.is_valid():
		on_confirm.call()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_answer(false)
