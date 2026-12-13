extends PanelContainer
## "ACHIEVEMENT UNLOCKED" banner (Phase 24, Step 465): a hex badge with the
## achievement's glyph, its name and requirement. Shares the centre-banner
## lane under the resource bar (one banner at a time), queues several unlocks,
## stays `show_seconds` of real time and fades. UI only: listens to the
## Achievements autoload.

const T := preload("res://scripts/ui/design/ui_tokens.gd")
const SURF := preload("res://scripts/ui/design/ui_surfaces.gd")
const GLYPHS := preload("res://scripts/ui/design/ui_glyphs.gd")
const BANNER := preload("res://scripts/ui/design/banner_lane.gd")

var show_seconds := 4.5
var fade_seconds := 0.6
var name_label: Label
var desc_label: Label
var badge: Control

var _ach: Node
var _queue: Array[String] = []
var _time_left := 0.0
var _glyph := "data"


func _ready() -> void:
	name = "AchievementToast"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	add_to_group(BANNER.GROUP)
	add_theme_stylebox_override(&"panel", SURF.plate(T.PANEL_RAISED, T.TEAL, {"cut": 10, "diag": true, "glow": Color(T.TEAL.r, T.TEAL.g, T.TEAL.b, 0.14), "outer_glow": Color(T.TEAL.r, T.TEAL.g, T.TEAL.b, 0.2), "top_bar": T.TEAL, "shadow": 0.7, "margin": 14}))
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(h)
	badge = Control.new()
	badge.custom_minimum_size = Vector2(56, 56)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.draw.connect(_draw_badge)
	h.add_child(badge)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	v.add_child(T.label("ACHIEVEMENT UNLOCKED", 12, T.TEAL, "mono"))
	name_label = T.label("", 22, T.TEXT_BRIGHT, "display_bold")
	name_label.name = "Name"
	v.add_child(name_label)
	desc_label = T.label("", 14, T.TEXT, "ui_medium")
	desc_label.name = "Description"
	v.add_child(desc_label)
	_ach = get_node_or_null(^"/root/Achievements")
	if _ach:
		_ach.achievement_unlocked.connect(_on_unlocked)


func _on_unlocked(id: String) -> void:
	_queue.append(id)
	if not visible and BANNER.is_free(self):
		_show_next()


func _show_next() -> void:
	if _queue.is_empty():
		visible = false
		return
	var d: Dictionary = _ach.get_definition(_queue.pop_front())
	name_label.text = String(d.get("name", "")).to_upper()
	desc_label.text = String(d.get("description", ""))
	_glyph = String(d.get("glyph", "data"))
	badge.queue_redraw()
	modulate.a = 1.0
	_time_left = show_seconds + fade_seconds
	visible = true
	_place.call_deferred()
	var a := get_node_or_null(^"/root/AudioManager")
	if a and a.has_method("play"):
		a.play("milestone")


func _place() -> void:
	var p := get_parent() as Control
	if p == null:
		return
	size = get_combined_minimum_size()
	var bar := p.get_node_or_null(^"ResourceBar") as Control
	var top := bar.get_global_rect().end.y + 12.0 if bar else 90.0
	global_position = Vector2(roundf((p.size.x - size.x) / 2.0), top)


func _process(delta: float) -> void:
	if not visible:
		if not _queue.is_empty() and BANNER.is_free(self):
			_show_next()
		return
	_time_left -= delta
	if _time_left <= fade_seconds:
		modulate.a = clampf(_time_left / fade_seconds, 0.0, 1.0)
	if _time_left <= 0.0:
		visible = false
		_show_next()


func _draw_badge() -> void:
	var c := badge.size / 2.0
	var r := minf(c.x, c.y) - 2.0
	var pts := PackedVector2Array()
	for i in 7:
		var a := TAU * float(i) / 6.0 - PI / 2.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	badge.draw_colored_polygon(pts.slice(0, 6), Color(T.TEAL.r, T.TEAL.g, T.TEAL.b, 0.18))
	badge.draw_polyline(pts, T.TEAL, 2.0, true)
	GLYPHS.draw(badge, _glyph, c, r * 0.5, T.TEXT_BRIGHT, 1.8)
