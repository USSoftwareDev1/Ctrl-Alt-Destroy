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


# Phase 23: a classified dossier card. The plain data labels (head, title,
# where, description, effects, queue) keep their text; the effects are shown
# colour-coded in a rich view, their plain label is kept as data only.
var _glyph: Label
var _stamp: Label
var _rule: ColorRect
var _effects_view: RichTextLabel
var _shown_id := -1
var _accent := UiTokens.CYAN


func _build() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE   # the panel itself decides whether it blocks
	add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 8)
	box.add_child(top)
	_glyph = UiTokens.label("◆", UiTokens.SIZE_SMALL, UiTokens.CYAN, "ui_bold")
	top.add_child(_glyph)
	head_label = UiTokens.label("", UiTokens.SIZE_SMALL, UiTokens.CYAN, "display")
	head_label.name = "Head"
	head_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_label.clip_text = true
	top.add_child(head_label)
	_stamp = UiTokens.label("", 12, UiTokens.CYAN, "tech")
	_stamp.name = "Stamp"
	top.add_child(_stamp)
	_rule = ColorRect.new()
	_rule.custom_minimum_size = Vector2(0, 1)
	box.add_child(_rule)
	title_label = UiTokens.label("", UiTokens.SIZE_TITLE, UiTokens.TEXT_BRIGHT, "display")
	title_label.name = "Title"
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title_label)
	where_label = UiTokens.label("", UiTokens.SIZE_LABEL, UiTokens.TEXT_DIM, "tech")
	where_label.name = "Where"
	box.add_child(where_label)
	description_label = UiTokens.label("", UiTokens.SIZE_BODY, UiTokens.TEXT, "ui_medium")
	description_label.name = "Description"
	description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(description_label)
	_effects_view = RichTextLabel.new()
	_effects_view.name = "EffectsView"
	_effects_view.bbcode_enabled = true
	_effects_view.fit_content = true
	_effects_view.scroll_active = false
	_effects_view.add_theme_font_override(&"normal_font", UiTokens.font("ui_medium"))
	_effects_view.add_theme_font_override(&"bold_font", UiTokens.font("ui_bold"))
	_effects_view.add_theme_font_size_override(&"normal_font_size", UiTokens.fs(UiTokens.SIZE_LABEL + 1))
	_effects_view.add_theme_font_size_override(&"bold_font_size", UiTokens.fs(UiTokens.SIZE_LABEL + 1))
	_effects_view.add_theme_constant_override(&"line_separation", 2)
	box.add_child(_effects_view)
	var data := Control.new()   # plain-text copies, never drawn
	data.name = "Data"
	data.visible = false
	box.add_child(data)
	effects_label = Label.new()
	effects_label.name = "Effects"
	data.add_child(effects_label)
	var row := HBoxContainer.new()
	box.add_child(row)
	queue_label = UiTokens.label("", UiTokens.SIZE_SMALL, UiTokens.TEXT_MUTED, "tech")
	queue_label.name = "Queue"
	queue_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(queue_label)
	dismiss_button = Button.new()
	dismiss_button.name = "Dismiss"
	dismiss_button.text = "Dismiss"
	dismiss_button.custom_minimum_size = Vector2(120, 0)
	dismiss_button.focus_mode = Control.FOCUS_NONE
	dismiss_button.pressed.connect(dismiss)
	row.add_child(dismiss_button)


func _restyle(accent: Color) -> void:
	_accent = accent
	var sb := UiTokens.box(UiTokens.PANEL_RAISED, Color(accent.r, accent.g, accent.b, 0.55), 1, UiTokens.CUT, 16, 18.0)
	sb.border_width_left = 3
	sb.shadow_color = Color(0, 0, 0, 0.55)
	add_theme_stylebox_override(&"panel", sb)
	for l in [_glyph, head_label, _stamp]:
		l.add_theme_color_override(&"font_color", accent)
	_rule.color = Color(accent.r, accent.g, accent.b, 0.3)


func _show_current() -> void:
	_popup = _ev.get_current_popup() if _ev else {}
	visible = not _popup.is_empty()
	if not visible:
		_shown_id = -1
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
	_effects_view.text = effects_bbcode(_popup.effects)
	_iconize_effects(_popup.effects)
	_effects_view.visible = effects_label.visible
	var waiting: int = _ev.get_pending_popups().size() - 1
	queue_label.text = "" if waiting <= 0 else "%d more report%s waiting" % [waiting, "" if waiting == 1 else "s"]
	# look: violet for the AI, red when it holds time, cyan otherwise
	if is_transmission():
		_restyle(UiTokens.VIOLET)
		_glyph.text = "◉"
		_stamp.text = "SUBJECT // LIVE"
	elif _popup.pause:
		_restyle(UiTokens.RED)
		_glyph.text = "◆"
		_stamp.text = "PRIORITY // TIME HELD"
	else:
		_restyle(UiTokens.CYAN)
		_glyph.text = "▲"
		_stamp.text = "CLASSIFIED"
	reset_size.call_deferred()   # fit the card to this report
	if int(_popup.id) != _shown_id:   # a new report: fade in, the AI types
		_shown_id = int(_popup.id)
		UiMotion.fade_in(self, UiMotion.STANDARD)
		description_label.visible_ratio = 1.0
		if is_transmission() and not UiMotion.reduced():
			description_label.visible_ratio = 0.0
			var t := create_tween()
			t.tween_property(description_label, ^"visible_ratio", 1.0, clampf(description_label.text.length() * 0.025, 0.4, 2.5))


## Effects coloured by kind: benefits teal "+", drawbacks amber "!".
static func effects_bbcode(effects: Array) -> String:
	var lines := PackedStringArray()
	for e in effects:
		var col: Color = UiTokens.TEAL if e.kind == "benefit" else (UiTokens.AMBER if e.kind == "drawback" else UiTokens.TEXT)
		var mark: String = "+" if e.kind == "benefit" else ("!" if e.kind == "drawback" else "·")
		lines.append("[color=#%s][b]%s[/b]  %s[/color]" % [col.to_html(false), mark, String(e.text).replace("[", "[lb]")])
	return "\n".join(lines)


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


# Visual-first pass: each effect line gets its glyph (teal benefit, amber drawback).
var _glyph_tex := {}
func _iconize_effects(effects: Array) -> void:
	if _glyph_tex.is_empty():
		_glyph_tex = await preload("res://scripts/ui/design/ui_glyphs.gd").bake(self, 32)
		if _glyph_tex.is_empty():
			return
	if _popup.is_empty() or _popup.get("effects", []) != effects:
		return
	_effects_view.clear()
	for i in effects.size():
		var e: Dictionary = effects[i]
		var col: Color = UiTokens.TEAL if e.kind == "benefit" else (UiTokens.AMBER if e.kind == "drawback" else UiTokens.TEXT)
		if i > 0:
			_effects_view.append_text("\n")
		_effects_view.add_image(_glyph_tex.get(preload("res://scripts/ui/design/ui_glyphs.gd").for_text(String(e.text))), 20, 20, col, INLINE_ALIGNMENT_CENTER)
		_effects_view.append_text("  [color=#%s]%s[/color]" % [col.to_html(false), String(e.text).replace("[", "[lb]")])
