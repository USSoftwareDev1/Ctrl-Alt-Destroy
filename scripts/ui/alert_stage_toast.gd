extends PanelContainer
## Interface notification shown whenever the opposition
## advances an alert stage (Opposition.alert_stage_changed with a higher
## stage): a red banner below the resource bar, e.g.
##   ⚠ ALERT STAGE 2: INVESTIGATION
##   Regional defensive bonuses become available.
## (the stage's name and description from data/opposition/alert_stages.json),
## A jump of several stages at once is one
## notification, for the stage reached. Falling stages are not announced.
## It stays for `show_seconds` (real time: it is only a display) and fades
## out; several advances in a row are queued and shown one after another.
##
## The warning sound, the system announcement and the intercepted command
## transmission are played by the AudioManager (Phase 22, Step 422), which
## replaced the tone this banner used to synthesise.
##
## UI only: listens to the Opposition and changes nothing in the simulation.

@export var heading_format: String = "⚠ ALERT STAGE %d: %s"
## How long each notification stays fully visible, in seconds.
@export var show_seconds: float = 5.0
## How long the fade out takes, in seconds.
@export var fade_seconds: float = 0.6
@export var warning_color: Color = Color(0.937, 0.325, 0.314)

var heading_label: Label
var text_label: Label

var _opp: Node
var _queue: Array = []                  # [[heading, text]]
var _time_left := 0.0


const BANNER := preload("res://scripts/ui/design/banner_lane.gd")


func _ready() -> void:
	theme_type_variation = &"PromptPanel"
	var sb = get_theme_stylebox(&"panel", &"PromptPanel")
	if sb is StyleBoxFlat:
		sb = sb.duplicate()
		sb.bg_color.a = 1.0
		sb.border_color = warning_color
		sb.set_border_width_all(2)
		add_theme_stylebox_override(&"panel", sb)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	add_to_group(BANNER.GROUP)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	heading_label = Label.new()
	heading_label.name = "Heading"
	heading_label.theme_type_variation = &"PromptTitle"
	heading_label.add_theme_color_override(&"font_color", warning_color)
	heading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading_label)
	text_label = Label.new()
	text_label.name = "Text"
	text_label.theme_type_variation = &"PromptText"
	text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(text_label)
	_opp = get_node_or_null(^"/root/Opposition")
	if _opp:
		_opp.alert_stage_changed.connect(_on_alert_stage_changed)


func _on_alert_stage_changed(old_stage: int, new_stage: int) -> void:
	if new_stage <= old_stage:
		return
	var st: Array = _opp.get_alert_stages()
	var name_text: String = st[new_stage].name if new_stage < st.size() else ""
	var desc: String = st[new_stage].description if new_stage < st.size() else ""
	_queue.append([heading_format % [new_stage, name_text.to_upper()], desc])
	if not visible and BANNER.is_free(self):
		_show_next()


func _show_next() -> void:
	if _queue.is_empty():
		visible = false
		return
	var item: Array = _queue.pop_front()
	heading_label.text = item[0]
	text_label.text = item[1]
	modulate.a = 1.0
	_time_left = show_seconds + fade_seconds
	visible = true


func _process(delta: float) -> void:
	if not visible:
		# Phase 23 (Step 439): wait for the shared banner lane to be free
		if not _queue.is_empty() and BANNER.is_free(self):
			_show_next()
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_show_next()
	elif _time_left < fade_seconds:
		modulate.a = _time_left / fade_seconds



## The text currently shown ("" if hidden) and how many are waiting (for tests).
func get_current() -> String:
	return heading_label.text + "\n" + text_label.text if visible else ""


func get_queued() -> int:
	return _queue.size()


## Closes the current notification at once (shows the next, if any).
func dismiss() -> void:
	_show_next()
