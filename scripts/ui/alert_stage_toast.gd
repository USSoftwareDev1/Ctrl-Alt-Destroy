extends PanelContainer
## Interface notification and warning sound shown whenever the opposition
## advances an alert stage (Opposition.alert_stage_changed with a higher
## stage): a red banner below the resource bar, e.g.
##   ⚠ ALERT STAGE 2: INVESTIGATION
##   Regional defensive bonuses become available.
## (the stage's name and description from data/opposition/alert_stages.json),
## and a short two-tone warning sound. A jump of several stages at once is one
## notification, for the stage reached. Falling stages are not announced.
## It stays for `show_seconds` (real time: it is only a display) and fades
## out; several advances in a row are queued and shown one after another,
## each with its sound.
##
## The warning sound is generated here (a fictional two-tone alarm built from
## a sine wave; no audio files): its pitches, length and volume are the
## exports below.
##
## UI only: listens to the Opposition and changes nothing in the simulation.

@export var heading_format: String = "⚠ ALERT STAGE %d: %s"
## How long each notification stays fully visible, in seconds.
@export var show_seconds: float = 5.0
## How long the fade out takes, in seconds.
@export var fade_seconds: float = 0.6
@export var warning_color: Color = Color(0.937, 0.325, 0.314)

@export_group("Warning sound")
@export var sound_enabled: bool = true
## The two alternating pitches of the alarm, in Hz.
@export var tone_high_hz: float = 880.0
@export var tone_low_hz: float = 660.0
## Length of each tone and how many tones (high, low, high, …).
@export var tone_seconds: float = 0.16
@export var tone_count: int = 4
## Loudness in decibels (0 = full).
@export var volume_db: float = -8.0

var heading_label: Label
var text_label: Label
var sound_player: AudioStreamPlayer
## How many warning sounds have started (for tests).
var sounds_played := 0

var _opp: Node
var _queue: Array = []                  # [[heading, text]]
var _time_left := 0.0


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
	sound_player = AudioStreamPlayer.new()
	sound_player.name = "WarningSound"
	sound_player.stream = make_warning_sound()
	sound_player.volume_db = volume_db
	add_child(sound_player)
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
	if not visible:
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
	if sound_enabled and sound_player.stream:
		sound_player.play()
		sounds_played += 1


func _process(delta: float) -> void:
	if not visible:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_show_next()
	elif _time_left < fade_seconds:
		modulate.a = _time_left / fade_seconds


## Builds the warning sound: tone_count alternating sine tones (high, low, …),
## each tone_seconds long with a short fade in and out, 16-bit mono.
func make_warning_sound() -> AudioStreamWAV:
	var rate := 22050
	var per := maxi(1, int(tone_seconds * rate))
	var ramp := maxi(1, int(0.01 * rate))
	var data := PackedByteArray()
	data.resize(per * maxi(1, tone_count) * 2)
	var i := 0
	for t in maxi(1, tone_count):
		var hz: float = tone_high_hz if t % 2 == 0 else tone_low_hz
		for n in per:
			var env := minf(1.0, minf(float(n) / ramp, float(per - n) / ramp))
			var v := int(sin(TAU * hz * n / rate) * env * 0.8 * 32767.0)
			data.encode_s16(i, v)
			i += 2
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.stereo = false
	s.data = data
	return s


## The text currently shown ("" if hidden) and how many are waiting (for tests).
func get_current() -> String:
	return heading_label.text + "\n" + text_label.text if visible else ""


func get_queued() -> int:
	return _queue.size()


## Closes the current notification at once (shows the next, if any).
func dismiss() -> void:
	_show_next()
