extends Control
## The glossary (Phase 23, Step 446): every game term from
## data/ui/glossary.json, grouped by section, with a search field that filters
## terms and definitions as you type. GlossaryPanel.open_in(parent).
## GlossaryPanel.lookup(term) gives a definition for tooltips.

const T := preload("res://scripts/ui/design/ui_tokens.gd")
const M := preload("res://scripts/ui/design/ui_motion.gd")
const DATA := "res://data/ui/glossary.json"
const SELF_PATH := "res://scripts/ui/glossary_panel.gd"

static var _terms: Array = []

var field: LineEdit
var list: VBoxContainer
var _panel: PanelContainer


static func terms() -> Array:
	if _terms.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		_terms = j.get("terms", []) if j is Dictionary else []
	return _terms


## The definition of a term ("" if none), case-insensitive.
static func lookup(term: String) -> String:
	var t := term.to_lower()
	for e in terms():
		if String(e.term).to_lower() == t:
			return String(e.text)
	return ""


static func open_in(parent: Node) -> Control:
	var p: Control = load(SELF_PATH).new()
	p.name = "GlossaryPanel"
	parent.add_child(p)
	return p


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.01, 0.02, 0.75)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_panel = PanelContainer.new()
	_panel.theme_type_variation = &"ModalPanel"
	_panel.custom_minimum_size = Vector2(760, 720)
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 12)
	_panel.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	head.add_child(T.label("GLOSSARY", 24, T.TEXT_BRIGHT, "display_bold"))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(T.label("%d TERMS" % terms().size(), 12, T.CYAN_DIM.lightened(0.3), "mono"))
	field = LineEdit.new()
	field.name = "Search"
	field.placeholder_text = "Search terms…"
	field.clear_button_enabled = true
	field.text_changed.connect(_fill)
	v.add_child(field)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override(&"separation", 10)
	scroll.add_child(list)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(foot)
	var close_b := Button.new()
	close_b.name = "CloseButton"
	close_b.text = "Close"
	close_b.custom_minimum_size = Vector2(160, 0)
	close_b.pressed.connect(queue_free)
	foot.add_child(close_b)
	_fill("")
	(func(): _panel.position = ((size - _panel.size) / 2.0).round()).call_deferred()
	M.fade_in(self, M.STANDARD)
	field.grab_focus.call_deferred()


## Number of terms currently listed (for tests).
func shown_count() -> int:
	var n := 0
	for c in list.get_children():
		if c.has_meta("term"):
			n += 1
	return n


func _fill(query: String) -> void:
	for c in list.get_children():
		c.queue_free()
		list.remove_child(c)
	var q := query.strip_edges().to_lower()
	var section := ""
	for e in terms():
		if q != "" and not (String(e.term).to_lower().contains(q) or String(e.text).to_lower().contains(q)):
			continue
		if String(e.section) != section:
			section = String(e.section)
			var cap := T.label("◢  " + section.to_upper(), 12, T.CYAN, "display")
			list.add_child(cap)
		var row := VBoxContainer.new()
		row.set_meta("term", String(e.term))
		row.add_theme_constant_override(&"separation", 0)
		row.add_child(T.label(String(e.term), 17, T.TEXT_BRIGHT, "ui_bold"))
		var d := T.label(String(e.text), 15, T.TEXT, "ui_medium")
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(680, 0)
		row.add_child(d)
		list.add_child(row)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		queue_free()
