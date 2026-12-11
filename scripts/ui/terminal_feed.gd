extends RichTextLabel
## Shows intelligence notifications in the terminal panel, one line each,
## newest at the bottom, e.g.
##   [Day 3, Hour 14]  INTEL  Brazil has reached 25% AI influence.
##
## UI only: reads the Intel global and never changes anything. It shows the
## notifications already in the feed when it starts, adds each new one as it
## arrives, keeps scrolled to the newest line unless you scroll up, and clears
## when a new world starts.

## Colour of the time stamp.
@export var time_color: Color = Color(0.49, 0.518, 0.565)
## Colour of the "INTEL" tag.
@export var tag_color: Color = Color(0.85, 0.45, 0.95)
## Tag shown before each notification.
@export var tag_text: String = "INTEL"
## Tag and colour per notification kind, used instead of the default tag
## (Step 302: random events show as EVENT).
@export var kind_tags: Dictionary = {"event": ["EVENT", Color(0.96, 0.7, 0.3)], "malfunction": ["AI", Color(0.937, 0.325, 0.314)], "ai_dialogue": ["AI ›", Color(0.655, 0.545, 0.98)], "endgame": ["ENDGAME", Color(0.937, 0.325, 0.314)], "outcome": ["OUTCOME", Color(0.937, 0.325, 0.314)], "archetype": ["ARCHETYPE", Color(0.655, 0.545, 0.98)]}
## (Step 331) Text colour per notification kind (others use the default
## colour): the AI's own words in violet.
@export var kind_text_colors: Dictionary = {"ai_dialogue": Color(0.769, 0.71, 0.992)}
## (Step 331) Filter: show the AI's dialogue in the feed (it's always kept in
## the dialogue history).
@export var show_ai_dialogue: bool = true
## Most lines shown (older ones are removed from the panel).
@export_range(10, 5000, 1) var max_lines: int = 300

var _intel: Node
var _lines: PackedStringArray = []


func _ready() -> void:
	bbcode_enabled = true
	scroll_active = true
	scroll_following = true
	selection_enabled = true
	focus_mode = Control.FOCUS_NONE
	_intel = get_node_or_null(^"/root/Intel")
	if _intel == null:
		push_warning("TerminalFeed: Intel autoload not found")
		return
	_intel.notification_added.connect(_on_notification)
	_intel.intel_reset.connect(_rebuild)
	_rebuild()


## Text of one notification line, with colour tags.
func format_line(n: Dictionary) -> String:
	var tag: Array = kind_tags.get(n.get("kind", ""), [tag_text, tag_color])
	var body: String = n.text.replace("[", "[lb]")
	if kind_text_colors.has(n.get("kind", "")):
		body = "[color=#%s]%s[/color]" % [(kind_text_colors[n.kind] as Color).to_html(false), body]
	return "[color=#%s][Day %d, Hour %02d][/color]  [color=#%s]%s[/color]  %s" % [
		time_color.to_html(false), n.day, n.hour, (tag[1] as Color).to_html(false), tag[0], body]


## Whether a notification passes the feed's filters.
func is_shown(n: Dictionary) -> bool:
	return show_ai_dialogue or n.get("kind", "") != "ai_dialogue"


## Turns the AI dialogue filter on or off and redraws the feed.
func set_show_ai_dialogue(on: bool) -> void:
	show_ai_dialogue = on
	if _intel:
		_rebuild()


## The lines currently shown, without colour tags.
func get_plain_lines() -> PackedStringArray:
	var out := PackedStringArray()
	var tags := RegEx.create_from_string("\\[/?color[^\\]]*\\]")
	for l in _lines:
		out.append(tags.sub(l, "", true).replace("[lb]", "["))
	return out


func _on_notification(n: Dictionary) -> void:
	if not is_shown(n):
		return
	_lines.append(format_line(n))
	if _lines.size() > max_lines:
		_lines = _lines.slice(_lines.size() - max_lines)
		_render()
	else:
		append_text(("\n" if _lines.size() > 1 else "") + _lines[_lines.size() - 1])


func _rebuild() -> void:
	_lines.clear()
	for n in _intel.get_notifications():
		if is_shown(n):
			_lines.append(format_line(n))
	if _lines.size() > max_lines:
		_lines = _lines.slice(_lines.size() - max_lines)
	_render()


func _render() -> void:
	clear()
	append_text("\n".join(_lines))
