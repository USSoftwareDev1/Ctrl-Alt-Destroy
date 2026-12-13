extends Control
## The complete settings menu (Phase 23, Step 450), a modal over the current
## screen, organized in tabs:
##   DISPLAY        boot sequence (433), CRT scanlines (434), atmosphere,
##                  developer tools
##   ACCESSIBILITY  interface text size (448), reduced motion (449),
##                  map colour palette (447)
##   AUDIO          every bus volume and the audio switches (Phase 22)
## Every control writes straight to UiSettings / AudioManager, which apply and
## save it. Open with SettingsPanel.open_in(parent). Escape or Close closes it.

const T := preload("res://scripts/ui/design/ui_tokens.gd")
const M := preload("res://scripts/ui/design/ui_motion.gd")
const SELF_PATH := "res://scripts/ui/settings_panel.gd"

signal closed()

var tabs: TabContainer
## key -> control (CheckBox / OptionButton / HSlider), for tests
var controls := {}
var _ui: Node
var _audio: Node
var _panel: PanelContainer


static func open_in(parent: Node) -> Control:
	var p: Control = load(SELF_PATH).new()
	p.name = "SettingsPanel"
	parent.add_child(p)
	return p


func _ready() -> void:
	_ui = get_node_or_null(^"/root/UiSettings")
	_audio = get_node_or_null(^"/root/AudioManager")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.01, 0.02, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_panel = PanelContainer.new()
	_panel.theme_type_variation = &"ModalPanel"
	_panel.custom_minimum_size = Vector2(760, 560)
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 14)
	_panel.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := T.label("SETTINGS", 24, T.TEXT_BRIGHT, "display_bold")
	head.add_child(title)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(T.label("EXTINCTION OS // CONFIGURATION", 12, T.CYAN_DIM.lightened(0.3), "mono"))
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(tabs)
	_build_display()
	_build_accessibility()
	_build_audio()
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override(&"separation", 12)
	box.add_child(foot)
	var reset := Button.new()
	reset.name = "ResetButton"
	reset.text = "Restore defaults"
	reset.pressed.connect(_reset)
	foot.add_child(reset)
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp2)
	var close_b := Button.new()
	close_b.name = "CloseButton"
	close_b.text = "Close"
	close_b.custom_minimum_size = Vector2(160, 0)
	close_b.pressed.connect(close)
	foot.add_child(close_b)
	_center.call_deferred()
	M.fade_in(self, M.STANDARD)


func _center() -> void:
	_panel.position = ((size - _panel.size) / 2.0).round()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _panel:
		_center()


func _page(title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title.capitalize()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	tabs.set_tab_title(tabs.get_tab_count() - 1, title)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override(&"separation", 16)
	scroll.add_child(v)
	return v


## A setting row: label + description on the left, the control on the right.
func _row(parent: Control, label: String, desc: String, control: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 20)
	parent.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override(&"separation", 0)
	row.add_child(left)
	left.add_child(T.label(label, 17, T.TEXT_BRIGHT, "ui_bold"))
	var d := T.label(desc, 14, T.TEXT_DIM, "ui_medium")
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(d)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)


func _toggle(key: String, on: bool, setter: Callable) -> CheckBox:
	var c := CheckBox.new()
	c.name = key
	c.text = "On" if on else "Off"
	c.button_pressed = on
	c.toggled.connect(func(v): c.text = "On" if v else "Off"; setter.call(v))
	controls[key] = c
	return c


func _build_display() -> void:
	var p := _page("DISPLAY")
	var schemes := preload("res://scripts/ui/design/ui_schemes.gd")
	var sc := OptionButton.new()
	sc.name = "scheme"
	for id in schemes.ORDER:
		sc.add_item(schemes.get_name_of(id))
		sc.set_item_tooltip(sc.item_count - 1, String(schemes.get_scheme(id).blurb))
	sc.selected = maxi(0, schemes.ORDER.find(String(_ui.get_value("scheme"))))
	sc.custom_minimum_size = Vector2(220, 0)
	sc.item_selected.connect(func(i): _ui.set_value("scheme", schemes.ORDER[i]))
	controls["scheme"] = sc
	_row(p, "Colour scheme", "The interface's colours: Cyan Command, Phosphor Green, Crimson Protocol (red, black and white), Ember Ops or Arctic White. The screen refreshes to apply it.", sc)
	_row(p, "Boot sequence", "Play the workstation start-up sequence when the game launches.", _toggle("boot", not bool(_ui.get_value("skip_boot")), func(v): _ui.set_value("skip_boot", not v)))
	_row(p, "Tutorial prompts", "Objective cards that teach the basics at the start of a new campaign. They switch off by themselves once the tutorial is finished.", _toggle("tutorial", bool(_ui.get_value("tutorial_prompts")), func(v): _ui.set_value("tutorial_prompts", v)))
	_row(p, "CRT scanlines", "A subtle scanline overlay across the whole interface.", _toggle("crt", bool(_ui.get_value("crt")), func(v): _ui.set_value("crt", v)))
	var atm := HSlider.new()
	atm.name = "atmosphere"
	atm.min_value = 0; atm.max_value = 100; atm.step = 5
	atm.custom_minimum_size = Vector2(220, 24)
	atm.value = float(_ui.get_value("atmosphere")) * 100.0
	atm.value_changed.connect(func(v): _ui.set_value("atmosphere", v / 100.0))
	controls["atmosphere"] = atm
	_row(p, "Atmospheric effects", "How strongly the workstation reacts to escalating danger: urgency tint, distortion and glow.", atm)
	_row(p, "Developer tools", "Show debug buttons and the tick counter in the header.", _toggle("developer", bool(_ui.get_value("developer")), func(v): _ui.set_value("developer", v)))


func _build_accessibility() -> void:
	var p := _page("ACCESSIBILITY")
	var ts := OptionButton.new()
	ts.name = "text_scale"
	for s in _ui.TEXT_SCALES:
		ts.add_item("%d%%" % int(round(s * 100.0)))
	ts.selected = maxi(0, _ui.TEXT_SCALES.find(float(_ui.get_value("text_scale"))))
	ts.item_selected.connect(func(i): _ui.set_value("text_scale", _ui.TEXT_SCALES[i]))
	controls["text_scale"] = ts
	_row(p, "Interface text size", "Scales all interface text and controls.", ts)
	_row(p, "Reduced motion", "Shortens or removes animations and freezes animated backgrounds.", _toggle("reduced_motion", bool(_ui.get_value("reduced_motion")), func(v): _ui.set_value("reduced_motion", v)))
	var pal := OptionButton.new()
	pal.name = "palette"
	for id in _ui.PALETTES:
		pal.add_item(String(_ui.PALETTE_LABELS[id]))
	pal.selected = maxi(0, _ui.PALETTES.find(String(_ui.get_value("palette"))))
	pal.item_selected.connect(func(i): _ui.set_value("palette", _ui.PALETTES[i]))
	controls["palette"] = pal
	_row(p, "Map colour palette", "Colour-blind friendly palettes for the world map overlays. Critical states are also marked with patterns and icons.", pal)


func _build_audio() -> void:
	var p := _page("AUDIO")
	if _audio == null:
		return
	for b in ["Master"] + _audio.BUSES:
		var s := HSlider.new()
		s.name = "vol_" + b
		s.min_value = 0; s.max_value = 100; s.step = 1
		s.custom_minimum_size = Vector2(220, 24)
		s.value = round(_audio.get_volume(b) * 100.0)
		s.value_changed.connect(func(v): _audio.set_volume(b, v / 100.0))
		controls["vol_" + b] = s
		_row(p, {"Alert": "Alerts"}.get(b, b), "Volume of the %s channel." % {"Master": "overall", "Alert": "alert"}.get(b, b.to_lower()), s)
	for k in _audio.OPTION_DEFAULTS:
		var on: bool = _audio.get_option(k)
		_row(p, String(_audio.OPTION_LABELS[k]), {"repetitive_warnings": "Terminal blips, scans, countermeasures and other frequent warnings.", "voice_announcements": "EXTINCTION OS spoken announcements.", "intercepts": "Radio chatter overheard from the government coalition.", "ai_voice": "The stolen AI speaks its lines aloud."}.get(k, ""), _toggle(k, on, func(v): _audio.set_option(k, v)))


func _reset() -> void:
	_ui.reset_to_defaults()
	close()
	open_in(get_parent())


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()
