extends PanelContainer
## Intelligence popup (Step 303): shows a major event (the oldest queued
## popup) with its title, where it happened, its description and its
## gameplay effects. UI only: EventManager decides what to show and keeps
## time paused for critical events (pause_on_popup); dismissing never
## applies anything.
##
## One popup at a time; more wait in the queue ("2 more reports waiting").
## It closes with Dismiss or Escape. While a decision waits, the decision
## dialog comes first and this popup stays hidden. It covers only its own
## panel, so a non-pausing popup lets the game carry on around it.

const KIND_PREFIX := {"benefit": "+ ", "drawback": "! "}

var _ev: Node
var _popup: Dictionary = {}
var head_label: Label
var title_label: Label
var where_label: Label
var description_label: Label
var effects_label: Label
var queue_label: Label
var dismiss_button: Button


func _ready() -> void:
	custom_minimum_size = Vector2(560, 0)
	_build()
	visible = false
	_ev = get_node_or_null(^"/root/EventManager")
	if _ev == null:
		return
	_ev.popup_queued.connect(func(_p): _show_current())
	_ev.popup_dismissed.connect(func(_p): _show_current())
	_ev.choice_queued.connect(func(_c): _show_current())
	_ev.choice_resolved.connect(func(_c, _o): _show_current())
	# Step 332: only the Dismiss button ever takes the mouse; the panel decides the rest
	for c in find_children("*", "Control", true, false):
		if not c is BaseButton:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_show_current()


func _build() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE   # the panel itself decides whether it blocks
	add_child(box)
	head_label = Label.new()
	head_label.name = "Head"
	head_label.theme_type_variation = &"AttributeName"
	box.add_child(head_label)
	title_label = Label.new()
	title_label.name = "Title"
	title_label.add_theme_font_size_override(&"font_size", 20)
	box.add_child(title_label)
	where_label = Label.new()
	where_label.name = "Where"
	where_label.theme_type_variation = &"AttributeName"
	box.add_child(where_label)
	description_label = Label.new()
	description_label.name = "Description"
	description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(description_label)
	effects_label = Label.new()
	effects_label.name = "Effects"
	effects_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(effects_label)
	var row := HBoxContainer.new()
	box.add_child(row)
	queue_label = Label.new()
	queue_label.name = "Queue"
	queue_label.theme_type_variation = &"AttributeName"
	queue_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(queue_label)
	dismiss_button = Button.new()
	dismiss_button.name = "Dismiss"
	dismiss_button.text = "Dismiss"
	dismiss_button.focus_mode = Control.FOCUS_NONE
	dismiss_button.pressed.connect(dismiss)
	row.add_child(dismiss_button)


func _show_current() -> void:
	_popup = _ev.get_current_popup() if _ev else {}
	visible = not _popup.is_empty()
	if not visible:
		return
	# Step 332: an AI transmission never blocks the game: clicks and the mouse
	# wheel go through it to the map (only Dismiss takes clicks), and Esc is
	# left for whatever else is open. Intelligence reports block as before.
	mouse_filter = Control.MOUSE_FILTER_IGNORE if is_transmission() else Control.MOUSE_FILTER_STOP
	head_label.text = String(_popup.get("head", "AI TRANSMISSION" if is_transmission() else "INTELLIGENCE REPORT")) + ("  —  time paused until dismissed" if _popup.pause else "")
	title_label.text = _popup.event
	where_label.text = _popup.where + ("" if _popup.parent == "" else "  ·  follow-up of " + _popup.parent)
	description_label.text = _popup.description
	description_label.visible = _popup.description != ""
	effects_label.text = effects_text(_popup.effects)
	effects_label.visible = effects_label.text != ""
	var waiting: int = _ev.get_pending_popups().size() - 1
	queue_label.text = "" if waiting <= 0 else "%d more report%s waiting" % [waiting, "" if waiting == 1 else "s"]


## Effects as lines marked "+ " (benefit) or "! " (drawback).
static func effects_text(effects: Array) -> String:
	return "\n".join(PackedStringArray(effects.map(func(e): return KIND_PREFIX.get(e.kind, "") + e.text)))


## Closes the report on screen (once; the next queued one appears).
func dismiss() -> void:
	if not _popup.is_empty():
		_ev.dismiss_popup(int(_popup.id))


## True while the popup shows an AI transmission (Step 331).
func is_transmission() -> bool:
	return _popup.get("kind", "") == "ai"


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and not is_transmission() and event.is_action_pressed(&"ui_cancel"):
		dismiss()
		get_viewport().set_input_as_handled()
