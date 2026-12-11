extends Control
## Event decision dialog (Step 300): shows the waiting choice event (the
## oldest queued decision) with its title, description and two options, each
## with its known benefits, costs and drawbacks. UI only: the decision itself
## is made by EventManager.choose().
##
## It covers the whole screen and blocks clicks behind it while a decision
## waits. There is no close button and Escape does nothing: the only way out
## is choosing an option. Each option button is disabled once pressed (and if
## the option can't be paid), so a decision is submitted only once. The
## simulation stays paused by the event manager's clock hold until the last
## queued decision is made.

const KIND_PREFIX := {"benefit": "+ ", "cost": "− ", "drawback": "! "}

var _ev: Node
var _choice: Dictionary = {}
var title_label: Label
var where_label: Label
var description_label: Label
var queue_label: Label
var option_buttons: Array[Button] = []
var option_texts: Array[Label] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	visible = false
	_ev = get_node_or_null(^"/root/EventManager")
	if _ev == null:
		return
	_ev.choice_queued.connect(func(_c): _show_current())
	_ev.choice_resolved.connect(func(_c, _o): _show_current())
	_show_current()


func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(640, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 10)
	panel.add_child(box)
	var head := Label.new()
	head.text = "EVENT — DECISION REQUIRED (time is paused)"
	head.name = "Head"
	head.theme_type_variation = &"AttributeName"
	box.add_child(head)
	title_label = Label.new()
	title_label.name = "Title"
	title_label.add_theme_font_size_override(&"font_size", 22)
	box.add_child(title_label)
	where_label = Label.new()
	where_label.name = "Where"
	where_label.theme_type_variation = &"AttributeName"
	box.add_child(where_label)
	description_label = Label.new()
	description_label.name = "Description"
	description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(description_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	box.add_child(row)
	for i in 2:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		var b := Button.new()
		b.name = "Option%d" % (i + 1)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_on_option.bind(i))
		col.add_child(b)
		var t := Label.new()
		t.name = "Option%dEffects" % (i + 1)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(t)
		option_buttons.append(b)
		option_texts.append(t)
	queue_label = Label.new()
	queue_label.name = "Queue"
	queue_label.theme_type_variation = &"AttributeName"
	box.add_child(queue_label)


## Shows the decision at the front of the queue, or hides when none waits.
func _show_current() -> void:
	_choice = _ev.get_current_choice() if _ev else {}
	visible = not _choice.is_empty()
	if not visible:
		return
	var d = _ev.get_definition(_choice.event)
	var head := find_child("Head", true, false) as Label
	if head:   # Step 333: requests from the AI read as such
		head.text = ("AI REQUEST" if d.ai_request else "EVENT") + " — DECISION REQUIRED (time is paused)"
	title_label.text = d.name
	where_label.text = where_text(_choice)
	description_label.text = d.description
	for i in 2:
		var o: Dictionary = d.options[i]
		option_buttons[i].text = o.label
		option_buttons[i].disabled = not _ev.is_option_available(_choice, i)
		option_buttons[i].tooltip_text = o.description
		option_texts[i].text = option_text(_ev, _choice.event, i)
	var waiting: int = _ev.get_pending_choices().size() - 1
	queue_label.text = "" if waiting <= 0 else "%d more decision%s waiting" % [waiting, "" if waiting == 1 else "s"]


## "Worldwide (59 countries)", "Europe (13 countries)", "France".
func where_text(c: Dictionary) -> String:
	var intel := get_node_or_null(^"/root/Intel")
	match String(c.get("scope", "global")):
		"country":
			return intel.country_name(c.country) if intel else c.country
		"continent":
			return "%s (%d countries)" % [c.continent, c.countries.size()]
		_:
			return "Worldwide (%d countries)" % c.countries.size()


## An option's description, then each known effect marked "+ " (benefit),
## "− " (cost) or "! " (drawback).
static func option_text(ev: Node, event_name: String, option: int) -> String:
	var d = ev.get_definition(event_name)
	var lines := PackedStringArray()
	if d.options[option].description != "":
		lines.append(d.options[option].description)
	for e in ev.describe_option(event_name, option):
		lines.append(KIND_PREFIX.get(e.kind, "") + e.text)
	return "\n".join(lines)


func _on_option(i: int) -> void:
	if _choice.is_empty():
		return
	for b in option_buttons:
		b.disabled = true   # submitted once; the next decision re-enables them
	if not _ev.choose(int(_choice.id), i):
		_show_current()   # refused (e.g. no longer the current decision)


## The dialog can't be dismissed: Escape and other cancel keys do nothing.
func _unhandled_key_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"ui_accept")):
		get_viewport().set_input_as_handled()
