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


# Phase 23 look: a held-time decision console. Option cards show each
# consequence colour-coded; the plain option labels stay as data only.
var _panel: PanelContainer
var _head: Label
var _cards: Array[PanelContainer] = []
var _views: Array[RichTextLabel] = []
var _shade: ColorRect
var _shown_id := -1
var _accent := UiTokens.AMBER


func _build() -> void:
	_shade = ColorRect.new()
	_shade.color = Color(0.005, 0.012, 0.02, 0.74)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.custom_minimum_size = Vector2(760, 0)
	center.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 10)
	_panel.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 8)
	box.add_child(top)
	var glyph := UiTokens.label("◆", UiTokens.SIZE_SMALL, UiTokens.AMBER, "ui_bold")
	glyph.name = "Glyph"
	top.add_child(glyph)
	_head = UiTokens.label("EVENT — DECISION REQUIRED (time is paused)", UiTokens.SIZE_SMALL, UiTokens.AMBER, "display")
	_head.name = "Head"
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_head)
	var held := UiTokens.label("‖ SIMULATION HELD", 12, UiTokens.AMBER, "tech")
	held.name = "Held"
	top.add_child(held)
	var rule := ColorRect.new()
	rule.name = "Rule"
	rule.custom_minimum_size = Vector2(0, 1)
	box.add_child(rule)
	title_label = UiTokens.label("", UiTokens.SIZE_HEADING - 4, UiTokens.TEXT_BRIGHT, "display")
	title_label.name = "Title"
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title_label)
	where_label = UiTokens.label("", UiTokens.SIZE_LABEL, UiTokens.TEXT_DIM, "tech")
	where_label.name = "Where"
	box.add_child(where_label)
	description_label = UiTokens.label("", UiTokens.SIZE_BODY + 1, UiTokens.TEXT, "ui_medium")
	description_label.name = "Description"
	description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(description_label)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	box.add_child(gap)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	box.add_child(row)
	var data := Control.new()   # plain-text copies of the option texts, never drawn
	data.name = "Data"
	data.visible = false
	box.add_child(data)
	for i in 2:
		var card := PanelContainer.new()
		card.name = "Option%dCard" % (i + 1)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(card)
		var col := VBoxContainer.new()
		col.add_theme_constant_override(&"separation", 8)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(col)
		var tag := UiTokens.label("OPTION %s" % ["A", "B"][i], 12, UiTokens.TEXT_DIM, "tech")
		tag.name = "Tag"
		col.add_child(tag)
		var b := Button.new()
		b.name = "Option%d" % (i + 1)
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 42)
		b.add_theme_font_override(&"font", UiTokens.font("ui_bold"))
		b.add_theme_font_size_override(&"font_size", UiTokens.fs(UiTokens.SIZE_VALUE + 1))
		b.pressed.connect(_on_option.bind(i))
		b.mouse_entered.connect(_hover_card.bind(i, true))
		b.mouse_exited.connect(_hover_card.bind(i, false))
		col.add_child(b)
		var v := RichTextLabel.new()
		v.name = "Option%dView" % (i + 1)
		v.bbcode_enabled = true
		v.fit_content = true
		v.scroll_active = false
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_font_override(&"normal_font", UiTokens.font("ui_medium"))
		v.add_theme_font_override(&"bold_font", UiTokens.font("ui_bold"))
		v.add_theme_font_override(&"italics_font", UiTokens.font("ui_medium"))
		v.add_theme_font_size_override(&"normal_font_size", UiTokens.fs(UiTokens.SIZE_LABEL + 1))
		v.add_theme_font_size_override(&"bold_font_size", UiTokens.fs(UiTokens.SIZE_LABEL + 1))
		v.add_theme_font_size_override(&"italics_font_size", UiTokens.fs(UiTokens.SIZE_LABEL + 1))
		v.add_theme_constant_override(&"line_separation", 3)
		col.add_child(v)
		var t := Label.new()
		t.name = "Option%dEffects" % (i + 1)
		data.add_child(t)
		option_buttons.append(b)
		option_texts.append(t)
		_cards.append(card)
		_views.append(v)
	queue_label = UiTokens.label("", UiTokens.SIZE_SMALL, UiTokens.TEXT_MUTED, "tech")
	queue_label.name = "Queue"
	box.add_child(queue_label)
	_restyle(UiTokens.AMBER)


func _restyle(accent: Color) -> void:
	_accent = accent
	var sb := UiTokens.box(UiTokens.PANEL_RAISED, Color(accent.r, accent.g, accent.b, 0.6), 1, UiTokens.CUT + 3, 22, 30.0)
	sb.border_width_top = 3
	sb.shadow_color = Color(0, 0, 0, 0.6)
	_panel.add_theme_stylebox_override(&"panel", sb)
	for n in ["Glyph", "Head", "Held"]:
		(_panel.find_child(n, true, false) as Label).add_theme_color_override(&"font_color", accent)
	(_panel.find_child("Rule", true, false) as ColorRect).color = Color(accent.r, accent.g, accent.b, 0.3)
	for i in _cards.size():
		_hover_card(i, false)


func _hover_card(i: int, on: bool) -> void:
	var off := option_buttons[i].disabled
	var border := UiTokens.LINE if off else (_accent if on else UiTokens.LINE_BRIGHT)
	var fill := UiTokens.PANEL_SUNKEN if not on or off else Color(_accent.r * 0.08, _accent.g * 0.08, _accent.b * 0.08, 0.98)
	_cards[i].add_theme_stylebox_override(&"panel", UiTokens.box(fill, border, 1, UiTokens.CUT, 14))
	_cards[i].modulate.a = 0.55 if off else 1.0


## Shows the decision at the front of the queue, or hides when none waits.
func _show_current() -> void:
	_choice = _ev.get_current_choice() if _ev else {}
	visible = not _choice.is_empty()
	if not visible:
		_shown_id = -1
		return
	var d = _ev.get_definition(_choice.event)
	var head := find_child("Head", true, false) as Label
	if head:   # Step 333: requests from the AI read as such
		head.text = ("AI REQUEST" if d.ai_request else "EVENT") + " — DECISION REQUIRED (time is paused)"
	_restyle(UiTokens.VIOLET if d.ai_request else UiTokens.AMBER)
	title_label.text = d.name
	where_label.text = where_text(_choice)
	description_label.text = d.description
	for i in 2:
		var o: Dictionary = d.options[i]
		option_buttons[i].text = o.label
		option_buttons[i].disabled = not _ev.is_option_available(_choice, i)
		option_buttons[i].tooltip_text = o.description
		option_texts[i].text = option_text(_ev, _choice.event, i)
		_views[i].text = option_bbcode(_ev, _choice.event, i)
		_iconize_option(i)
		_hover_card(i, false)
	var waiting: int = _ev.get_pending_choices().size() - 1
	queue_label.text = "" if waiting <= 0 else "%d more decision%s waiting" % [waiting, "" if waiting == 1 else "s"]
	queue_label.visible = waiting > 0
	if int(_choice.id) != _shown_id:
		_shown_id = int(_choice.id)
		UiMotion.fade_in(_shade, UiMotion.STANDARD)
		UiMotion.fade_in(_panel, UiMotion.STANDARD)


## The option text coloured: description dimmed, benefits teal "+", costs
## amber "−", drawbacks red "!".
static func option_bbcode(ev: Node, event_name: String, option: int) -> String:
	var d = ev.get_definition(event_name)
	var lines := PackedStringArray()
	if d.options[option].description != "":
		lines.append("[color=#%s][i]%s[/i][/color]" % [UiTokens.TEXT_DIM.to_html(false), String(d.options[option].description).replace("[", "[lb]")])
	for e in ev.describe_option(event_name, option):
		var col: Color = {"benefit": UiTokens.TEAL, "cost": UiTokens.AMBER, "drawback": UiTokens.RED}.get(e.kind, UiTokens.TEXT)
		lines.append("[color=#%s][b]%s[/b]  %s[/color]" % [col.to_html(false), KIND_PREFIX.get(e.kind, "· ").strip_edges(), String(e.text).replace("[", "[lb]")])
	return "\n".join(lines)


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


# Visual-first pass: each consequence line gets its glyph.
var _glyph_tex := {}
func _iconize_option(i: int) -> void:
	if _glyph_tex.is_empty():
		_glyph_tex = await preload("res://scripts/ui/design/ui_glyphs.gd").bake(self, 32)
		if _glyph_tex.is_empty():
			return
	if _choice.is_empty() or not _choice.has("event") or not visible:
		return
	var view: RichTextLabel = _views[i]
	var d = _ev.get_definition(_choice.event)
	view.clear()
	var first := true
	if d.options[i].description != "":
		view.append_text("[color=#%s][i]%s[/i][/color]" % [UiTokens.TEXT_DIM.to_html(false), String(d.options[i].description).replace("[", "[lb]")])
		first = false
	for e in _ev.describe_option(_choice.event, i):
		var col: Color = {"benefit": UiTokens.TEAL, "cost": UiTokens.AMBER, "drawback": UiTokens.RED}.get(e.kind, UiTokens.TEXT)
		if not first:
			view.append_text("\n")
		first = false
		view.add_image(_glyph_tex.get(preload("res://scripts/ui/design/ui_glyphs.gd").for_text(String(e.text))), 20, 20, col, INLINE_ALIGNMENT_CENTER)
		view.append_text("  [color=#%s]%s[/color]" % [col.to_html(false), String(e.text).replace("[", "[lb]")])
