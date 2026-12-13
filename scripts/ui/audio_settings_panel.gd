extends PanelContainer
## Audio settings (Phase 22, Steps 430-431), UI only: one volume slider per
## audio bus (Master, Music, Interface, Ambience, Alert, Voice) and switches
## for repetitive warning sounds, the system voice and the intercepted
## government transmissions. Every change goes straight to the AudioManager,
## which applies and saves it (user://audio_settings.cfg).
##
## Open it with AudioSettingsPanel.open_in(parent): it covers its parent with a
## dim backdrop and closes with the Close button or Escape.

const PANEL_PATH := "res://scripts/ui/audio_settings_panel.gd"
const BUS_LABELS := {"Master": "Master", "Music": "Music", "Interface": "Interface", "Ambience": "Ambience", "Alert": "Alerts", "Voice": "Voice"}

## bus name -> HSlider (0-100)
var sliders := {}
## bus name -> Label showing the percentage
var value_labels := {}
## option key -> CheckBox
var checks := {}
var close_button: Button

var _audio: Node


## Adds an audio settings panel over `parent` (with a backdrop) and returns it.
static func open_in(parent: Node) -> Control:
	var shade := ColorRect.new()
	shade.name = "AudioSettings"
	shade.color = Color(0, 0, 0, 0.55)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel: PanelContainer = load(PANEL_PATH).new()
	panel.name = "Panel"
	shade.add_child(panel)
	parent.add_child(shade)
	return shade


func _ready() -> void:
	_audio = get_node_or_null(^"/root/AudioManager")
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(520, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 10)
	add_child(box)
	var title := Label.new()
	title.text = "AUDIO"
	title.add_theme_font_override(&"font", UiTokens.font("display_bold"))
	title.add_theme_font_size_override(&"font_size", UiTokens.fs(22))
	title.add_theme_color_override(&"font_color", UiTokens.CYAN)
	box.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 14)
	box.add_child(grid)
	var buses: Array = ["Master"]
	if _audio:
		buses.append_array(_audio.BUSES)
	for b in buses:
		var l := Label.new()
		l.text = String(BUS_LABELS.get(b, b))
		l.custom_minimum_size = Vector2(110, 0)
		grid.add_child(l)
		var s := HSlider.new()
		s.name = "%sSlider" % b
		s.min_value = 0
		s.max_value = 100
		s.step = 1
		s.custom_minimum_size = Vector2(300, 24)
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.value = round((_audio.get_volume(b) if _audio else 1.0) * 100.0)
		s.value_changed.connect(_on_slider.bind(b))
		grid.add_child(s)
		var v := Label.new()
		v.custom_minimum_size = Vector2(48, 0)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.text = "%d%%" % int(s.value)
		grid.add_child(v)
		sliders[b] = s
		value_labels[b] = v
	box.add_child(HSeparator.new())
	if _audio:
		for k in _audio.OPTION_DEFAULTS:
			var c := CheckBox.new()
			c.name = "%sCheck" % k
			c.text = String(_audio.OPTION_LABELS.get(k, k))
			c.button_pressed = _audio.get_option(k)
			c.toggled.connect(_on_option.bind(k))
			box.add_child(c)
			checks[k] = c
	close_button = Button.new()
	close_button.name = "CloseButton"
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(140, 40)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_button.pressed.connect(close)
	box.add_child(close_button)
	_center.call_deferred()


func _center() -> void:
	var p := get_parent() as Control
	if p:
		position = (p.size - size) / 2.0


func _on_slider(value: float, bus: String) -> void:
	value_labels[bus].text = "%d%%" % int(value)
	if _audio:
		_audio.set_volume(bus, value / 100.0)


func _on_option(on: bool, key: String) -> void:
	if _audio:
		_audio.set_option(key, on)


func close() -> void:
	var p := get_parent()
	if p and p.name == "AudioSettings":
		p.queue_free()
	else:
		queue_free()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()
