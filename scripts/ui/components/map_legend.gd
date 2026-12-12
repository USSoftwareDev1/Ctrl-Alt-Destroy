extends Control
## Phase 23: the map's colour key. Shows the current overlay's name and its
## colour scale from 0 to 100 exactly as the map paints it (palette and land
## tint included, sampled from WorldMap.color_for_value), with tick marks at
## 25 / 50 / 75. Display only; follows overlay and palette changes.

const STEPS := 48

var map: Control
var _title := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # never takes clicks meant for the map
	custom_minimum_size = Vector2(260, 52)
	if map and map.has_signal("overlay_changed"):
		map.overlay_changed.connect(func(_i): _refresh())
	var ui := get_node_or_null(^"/root/UiSettings")
	if ui and ui.has_signal("changed"):
		ui.changed.connect(func(k, _v): if k == "palette": _refresh.call_deferred())
	_refresh()


func _refresh() -> void:
	var o: Resource = map.get_overlay() if map and map.has_method("get_overlay") else null
	_title = String(o.display_name).to_upper() if o else ""
	tooltip_text = String(o.description) if o else ""
	visible = o != null
	queue_redraw()


## The colour the key shows at `value` (0–100): the map's own.
func color_at(value: float) -> Color:
	return map.color_for_value(value) if map else Color.BLACK


func _draw() -> void:
	if map == null:
		return
	draw_style_box(UiTokens.box(Color(0.02, 0.035, 0.048, 0.86), UiTokens.LINE, 1, UiTokens.CUT_SMALL, 0), Rect2(Vector2.ZERO, size))
	var f := UiTokens.font("tech")
	draw_string(f, Vector2(12, 17), "◢ " + _title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, 12, UiTokens.CYAN)
	var bar := Rect2(12, 24, size.x - 24, 9)
	var w := bar.size.x / STEPS
	for i in STEPS:
		draw_rect(Rect2(bar.position.x + i * w, bar.position.y, w + 0.6, bar.size.y), color_at(100.0 * (i + 0.5) / STEPS))
	draw_rect(bar, UiTokens.LINE_BRIGHT, false, 1.0)
	for k in [25, 50, 75]:
		var x: float = bar.position.x + bar.size.x * k / 100.0
		draw_line(Vector2(x, bar.end.y), Vector2(x, bar.end.y + 3), UiTokens.TEXT_MUTED, 1.0)
	draw_string(f, Vector2(bar.position.x, bar.end.y + 14), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiTokens.TEXT_DIM)
	draw_string(f, Vector2(bar.position.x + bar.size.x / 2.0 - 8, bar.end.y + 14), "50", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiTokens.TEXT_DIM)
	draw_string(f, Vector2(bar.end.x - 22, bar.end.y + 14), "100", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiTokens.TEXT_DIM)
