extends VBoxContainer
## Intel screen: a meter for one of the opposition's percentage statistics,
## e.g. GLOBAL GOVERNMENT AWARENESS (awareness), GLOBAL TRACE PROGRESS
## (trace_progress) or OPPOSITION RESEARCH (research_progress, with the
## current research named on its own line: show_current_research).
##
## Display only: reads the Opposition global's OppositionState every frame and
## never changes it, so it always shows the current value (also after a new
## game replaces the state). Shows a heading, the value as a percentage with
## one decimal (rounded down, so it never shows more than there is), a bar
## from 0 to 100% in the meter's colour and a one-line explanation; hovering
## explains it too.

## The OppositionState statistic shown (a percentage, 0–100).
@export var stat: StringName = &"awareness"
@export var heading_text: String = "GLOBAL GOVERNMENT AWARENESS"
@export var caption_text: String = "How seriously the fictional world perceives the threat."
## Tooltip prefix (the statistic's name).
@export var tooltip_name: String = "Government awareness"
## Also show the opposition's current research (the front of its research
## queue, by name; "None" when the queue is empty) on a line under the heading.
@export var show_current_research: bool = false
## Text of that line; %s = the technology's name.
@export var current_research_format: String = "Current research: %s"
@export var no_research_text: String = "None"
## Bar colours: the filled part and the empty track.
@export var fill_color: Color = Color(0.961, 0.647, 0.141)
@export var track_color: Color = Color(0.16, 0.165, 0.18)

var heading_label: Label
var research_label: Label
var value_label: Label
var bar: ProgressBar
var caption_label: Label

var _opp: Node


func _ready() -> void:
	_opp = get_node_or_null(^"/root/Opposition")
	add_theme_constant_override(&"separation", 6)
	mouse_filter = Control.MOUSE_FILTER_PASS
	heading_label = Label.new()
	heading_label.name = "Heading"
	heading_label.text = heading_text
	heading_label.theme_type_variation = &"AttributeName"
	add_child(heading_label)
	if show_current_research:
		research_label = Label.new()
		research_label.name = "CurrentResearch"
		research_label.theme_type_variation = &"AttributeValue"
		research_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		add_child(research_label)
	value_label = Label.new()
	value_label.name = "Value"
	value_label.theme_type_variation = &"InfoTitle"
	value_label.add_theme_color_override(&"font_color", fill_color)
	add_child(value_label)
	bar = ProgressBar.new()
	bar.name = "Bar"
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.custom_minimum_size.y = 12
	bar.mouse_filter = Control.MOUSE_FILTER_PASS
	var track := StyleBoxFlat.new()
	track.bg_color = track_color
	track.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override(&"background", track)
	bar.add_theme_stylebox_override(&"fill", fill)
	add_child(bar)
	caption_label = Label.new()
	caption_label.name = "Caption"
	caption_label.text = caption_text
	caption_label.theme_type_variation = &"AttributeName"
	caption_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(caption_label)
	tooltip_text = "%s: %s" % [tooltip_name, caption_text]
	if _opp == null:
		push_warning("OppositionMeter: Opposition autoload not found")
	refresh()


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		refresh()


## Re-reads the value.
func refresh() -> void:
	var v: float = _opp.get_state().get_value(stat) if _opp and _opp.get_state() else 0.0
	var txt := format_value(v)
	if value_label.text != txt:
		value_label.text = txt
	if bar.value != v:
		bar.value = v
	if research_label:
		var line := current_research_format % current_research_name(_opp)
		if research_label.text != line:
			research_label.text = line


## The display name of the opposition's current research: its upgrade name
## if it is one of the opposition's upgrades, otherwise its id; the
## no_research_text when the queue is empty.
func current_research_name(opp: Node) -> String:
	var id: String = opp.get_current_research() if opp else ""
	if id == "":
		return no_research_text
	var d = opp.get_upgrade_definition(id) if opp.has_method("get_upgrade_definition") else null
	return d.name if d else id


## "12.3%" (rounded down to one decimal).
static func format_value(v: float) -> String:
	return "%.1f%%" % (floorf(clampf(v, 0.0, 100.0) * 10.0 + 1e-9) / 10.0)
