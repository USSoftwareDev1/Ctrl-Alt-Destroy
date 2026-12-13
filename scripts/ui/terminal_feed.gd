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
@export var time_color: Color = Color(0.3, 0.38, 0.43)
## Colour of the "INTEL" tag.
@export var tag_color: Color = Color(0.24, 0.86, 0.95)
## Tag shown before each notification.
@export var tag_text: String = "INTEL"
## Tag and colour per notification kind, used instead of the default tag
## (Step 302: random events show as EVENT).
@export var kind_tags: Dictionary = {"event": ["EVENT", Color(1.0, 0.71, 0.28)], "malfunction": ["AI", Color(1.0, 0.33, 0.37)], "ai_dialogue": ["◉ SUBJECT", Color(0.66, 0.55, 1.0)], "endgame": ["ENDGAME", Color(1.0, 0.33, 0.37)], "outcome": ["OUTCOME", Color(1.0, 0.33, 0.37)], "archetype": ["ARCHETYPE", Color(0.66, 0.55, 1.0)], "opposition": ["COALITION", Color(1.0, 0.71, 0.28)], "synergy": ["SYNERGY", Color(0.16, 0.76, 0.66)], "conflict": ["CONFLICT", Color(1.0, 0.71, 0.28)], "crisis": ["CRISIS", Color(0.5, 0.6, 0.66)], "world_event": ["WORLD", Color(1.0, 0.71, 0.28)]}
## (Step 331) Text colour per notification kind (others use the default
## colour): the AI's own words in violet.
@export var kind_text_colors: Dictionary = {"ai_dialogue": Color(0.8, 0.74, 1.0)}
## Phase 23 (Steps 440–441): priority glyph colours, and the lowest priority
## shown (0 all, 1 important and critical, 2 critical only).
@export var priority_colors: Array[Color] = [Color(0.3, 0.38, 0.43), Color(1.0, 0.71, 0.28), Color(1.0, 0.33, 0.37)]
var min_priority := 0
const PRIORITY := preload("res://scripts/ui/design/ui_priority.gd")
## (Step 331) Filter: show the AI's dialogue in the feed (it's always kept in
## the dialogue history).
@export var show_ai_dialogue: bool = true
## Most lines shown (older ones are removed from the panel).
@export_range(10, 5000, 1) var max_lines: int = 300

var _intel: Node
var _lines: PackedStringArray = []


func _ready() -> void:
	if tag_color.is_equal_approx(Color(0.24, 0.86, 0.95)):
		tag_color = UiTokens.CYAN
	bbcode_enabled = true
	scroll_active = true
	scroll_following = true
	selection_enabled = true
	focus_mode = Control.FOCUS_NONE
	_intel = get_node_or_null(^"/root/Intel")
	if _intel == null:
		push_warning("TerminalFeed: Intel autoload not found")
		return
	# Step 435: a faint phosphor glow on the terminal text, a glowing selection
	add_theme_color_override(&"font_shadow_color", Color(UiTokens.CYAN.r, UiTokens.CYAN.g, UiTokens.CYAN.b, 0.10))
	add_theme_constant_override(&"shadow_outline_size", 5)
	add_theme_constant_override(&"shadow_offset_x", 0)
	add_theme_constant_override(&"shadow_offset_y", 0)
	add_theme_color_override(&"selection_color", Color(UiTokens.CYAN.r, UiTokens.CYAN.g, UiTokens.CYAN.b, 0.32))
	add_theme_color_override(&"font_selected_color", Color(0.93, 0.98, 1.0))
	_intel.notification_added.connect(_on_notification)
	_intel.intel_reset.connect(_rebuild)
	_rebuild()
	_bake_icons()


## Text of one notification line, with colour tags.
func format_line(n: Dictionary) -> String:
	var tag: Array = kind_tags.get(n.get("kind", ""), [tag_text, tag_color])
	var body: String = n.text.replace("[", "[lb]")
	if kind_text_colors.has(n.get("kind", "")):
		body = "[color=#%s]%s[/color]" % [(kind_text_colors[n.kind] as Color).to_html(false), body]
	var pr := PRIORITY.of(n)
	if pr == PRIORITY.CRITICAL:
		body = "[b]%s[/b]" % body
	return "[color=#%s][Day %d, Hour %02d][/color] [color=#%s]%s[/color] [color=#%s]%s[/color]  %s" % [
		time_color.to_html(false), n.day, n.hour, priority_colors[pr].to_html(false), PRIORITY.GLYPHS[pr], (tag[1] as Color).to_html(false), tag[0], body]


## Whether a notification passes the feed's filters.
func is_shown(n: Dictionary) -> bool:
	if PRIORITY.of(n) < min_priority:
		return false
	return show_ai_dialogue or n.get("kind", "") != "ai_dialogue"


## Step 441: hides lines below a priority (0 all, 1 important+, 2 critical).
func set_min_priority(p: int) -> void:
	min_priority = clampi(p, 0, 2)
	if _intel:
		_rebuild()


## Turns the AI dialogue filter on or off and redraws the feed.
func set_show_ai_dialogue(on: bool) -> void:
	show_ai_dialogue = on
	if _intel:
		_rebuild()


## The lines currently shown, without colour tags.
func get_plain_lines() -> PackedStringArray:
	var out := PackedStringArray()
	var tags := RegEx.create_from_string("\\[/?(color|b)[^\\]]*\\]")
	for l in _lines:
		out.append(tags.sub(l, "", true).replace("[lb]", "["))
	return out


# ---- Visual-first pass: an icon per kind instead of the tag word ------------

const GLYPHS := preload("res://scripts/ui/design/ui_glyphs.gd")
## kind -> glyph drawn at the start of each line.
const KIND_GLYPHS := {"": "exposure", "event": "alert_level", "malfunction": "crisis", "ai_dialogue": "ai_influence",
	"endgame": "collapse", "outcome": "collapse", "archetype": "digitalization", "opposition": "government_capacity",
	"synergy": "research_capacity", "conflict": "alert_level", "crisis": "crisis", "world_event": "international_cooperation"}
var _icons := {}        # kind -> Texture2D (baked once from the glyphs)
var _kinds: Array = []  # kind of each line in _lines
var _shows: Array = []  # display text of each line (compact, no tag word)


func _kind_color(kind: String) -> Color:
	var tag: Array = kind_tags.get(kind, [tag_text, tag_color])
	return tag[1]


## The line as shown: a compact day·hour stamp, the priority mark, the body.
func display_line(n: Dictionary) -> String:
	var body: String = n.text.replace("[", "[lb]")
	if kind_text_colors.has(n.get("kind", "")):
		body = "[color=#%s]%s[/color]" % [(kind_text_colors[n.kind] as Color).to_html(false), body]
	var pr := PRIORITY.of(n)
	if pr == PRIORITY.CRITICAL:
		body = "[b]%s[/b]" % body
	var mark := "" if pr == PRIORITY.ORDINARY else "[color=#%s]%s[/color] " % [priority_colors[pr].to_html(false), PRIORITY.GLYPHS[pr]]
	return "[color=#%s]%03d·%02d[/color]  %s%s" % [time_color.to_html(false), n.day, n.hour, mark, body]


# Draws every kind's glyph into a small offscreen strip once and cuts it into
# textures the feed can place inline. Without a renderer (headless) the
# feed keeps its text tags.
func _bake_icons() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var kinds := KIND_GLYPHS.keys()
	var cell := 32
	var vp := SubViewport.new()
	vp.size = Vector2i(cell * kinds.size(), cell)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var canvas := Control.new()
	canvas.size = Vector2(vp.size)
	canvas.draw.connect(func():
		for i in kinds.size():
			var col := _kind_color(String(kinds[i]))
			var c := Vector2(cell * i + cell / 2.0, cell / 2.0)
			canvas.draw_circle(c, 14.0, Color(col.r, col.g, col.b, 0.14))
			GLYPHS.draw(canvas, KIND_GLYPHS[kinds[i]], c, 10.0, col, 2.2))
	vp.add_child(canvas)
	add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(vp):
		return
	var img := vp.get_texture().get_image()
	if img and not img.is_empty():
		for i in kinds.size():
			_icons[String(kinds[i])] = ImageTexture.create_from_image(img.get_region(Rect2i(cell * i, 0, cell, cell)))
	vp.queue_free()
	_render()


func _on_notification(n: Dictionary) -> void:
	if not is_shown(n):
		return
	_lines.append(format_line(n))
	_kinds.append(String(n.get("kind", "")))
	_shows.append(display_line(n))
	if _lines.size() > max_lines:
		_lines = _lines.slice(_lines.size() - max_lines)
		_kinds = _kinds.slice(_kinds.size() - max_lines)
		_shows = _shows.slice(_shows.size() - max_lines)
		_render()
	else:
		if _lines.size() > 1:
			append_text("\n")
		_render_line(_lines.size() - 1)


func _rebuild() -> void:
	_lines.clear()
	_kinds.clear()
	_shows.clear()
	for n in _intel.get_notifications():
		if is_shown(n):
			_lines.append(format_line(n))
			_kinds.append(String(n.get("kind", "")))
			_shows.append(display_line(n))
	if _lines.size() > max_lines:
		_lines = _lines.slice(_lines.size() - max_lines)
		_kinds = _kinds.slice(_kinds.size() - max_lines)
		_shows = _shows.slice(_shows.size() - max_lines)
	_render()


func _render() -> void:
	clear()
	if _icons.is_empty() or _shows.size() != _lines.size():
		append_text("\n".join(_lines))
		return
	for i in _lines.size():
		if i > 0:
			append_text("\n")
		_render_line(i)


func _render_line(i: int) -> void:
	var k: String = _kinds[i] if i < _kinds.size() else ""
	var tex: Texture2D = _icons.get(k, _icons.get("")) if i < _kinds.size() else null
	if tex == null or i >= _shows.size():
		append_text(_lines[i])
		return
	var stamp_end := String(_shows[i]).find("[/color]") + 8
	append_text(String(_shows[i]).substr(0, stamp_end) + " ")
	add_image(tex, 22, 22, Color(1, 1, 1), INLINE_ALIGNMENT_CENTER)
	append_text(" " + String(_shows[i]).substr(stamp_end))
