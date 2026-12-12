extends PanelContainer
## Interface notification shown whenever a synergy activates: a banner below
## the resource bar, e.g.
##   SYNERGY ACTIVATED
##   Deep Thought: −10% Research time
## It stays for `show_seconds` (real time: it is only a display) and then
## fades out. Several activations in a row are queued and shown one after
## another. Deactivations are not shown here (they are in the terminal).
##
## UI only: listens to Synergies.synergy_changed.

@export var heading_text: String = "SYNERGY ACTIVATED"
## How long each notification stays fully visible, in seconds.
@export var show_seconds: float = 4.0
## How long the fade out takes, in seconds.
@export var fade_seconds: float = 0.6

var heading_label: Label
var text_label: Label

var _syn: Node
var _queue: Array[String] = []
var _time_left := 0.0


const BANNER := preload("res://scripts/ui/design/banner_lane.gd")


func _ready() -> void:
	theme_type_variation = &"PromptPanel"
	var sb = get_theme_stylebox(&"panel", &"PromptPanel")
	if sb is StyleBoxFlat:
		sb = sb.duplicate()
		sb.bg_color.a = 1.0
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
	heading_label.text = heading_text
	heading_label.theme_type_variation = &"PromptTitle"
	heading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading_label)
	text_label = Label.new()
	text_label.name = "Text"
	text_label.theme_type_variation = &"PromptText"
	text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(text_label)
	_syn = get_node_or_null(^"/root/Synergies")
	if _syn:
		_syn.synergy_changed.connect(_on_synergy_changed)


func _on_synergy_changed(id: String, active: bool) -> void:
	if not active:
		return
	var d: Dictionary = _syn.get_definition(id)
	if d.is_empty():
		return
	_queue.append("%s: %s" % [d.name, _syn.describe_effects(id)])
	if not visible and BANNER.is_free(self):
		_show_next()


func _show_next() -> void:
	if _queue.is_empty():
		visible = false
		return
	text_label.text = _queue.pop_front()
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
	return text_label.text if visible else ""


func get_queued() -> int:
	return _queue.size()


## Closes the current notification at once (shows the next, if any).
func dismiss() -> void:
	_show_next()
