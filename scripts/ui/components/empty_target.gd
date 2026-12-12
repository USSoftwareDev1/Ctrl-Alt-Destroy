extends Control
## Phase 23: the info panel's empty state. While no country is selected (and
## the panel isn't showing an upgrade), a slowly turning targeting reticle and
## a hint fill the empty panel. Display only.

var map: Control
var hide_when: Control   # e.g. the upgrade details, which use the same panel
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := UiTokens.label("NO TARGET SELECTED", 14, UiTokens.CYAN, "display")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title.position = Vector2(-150, 206)
	title.size = Vector2(300, 20)
	add_child(title)
	var hint := UiTokens.label("Click any country on the map to inspect its stability, security, infrastructure and AI influence.", 14, UiTokens.TEXT_DIM, "ui_medium")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.position = Vector2(-130, 234)
	hint.size = Vector2(260, 60)
	hint.set_anchors_preset(Control.PRESET_CENTER_TOP, true)
	add_child(hint)


func _process(delta: float) -> void:
	var show: bool = map != null and map.selected_region_id == "" and (hide_when == null or not hide_when.visible)
	if visible != show:
		visible = show
	if visible:
		_t += delta * (0.0 if UiMotion.reduced() else 1.0)
		queue_redraw()


func _draw() -> void:
	var c := Vector2(size.x / 2.0, 130)
	var dim := Color(UiTokens.CYAN.r, UiTokens.CYAN.g, UiTokens.CYAN.b, 0.35)
	draw_arc(c, 44, 0, TAU, 64, Color(UiTokens.CYAN.r, UiTokens.CYAN.g, UiTokens.CYAN.b, 0.18), 1.0, true)
	for k in 4:   # four turning arc segments
		var a := _t * 0.5 + k * TAU / 4.0
		draw_arc(c, 34, a, a + 0.9, 16, dim, 2.0, true)
	for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		draw_line(c + d * 50, c + d * 60, dim, 1.5)
	var blink := 0.5 + 0.5 * sin(_t * 3.0)
	draw_circle(c, 3.0, Color(UiTokens.CYAN.r, UiTokens.CYAN.g, UiTokens.CYAN.b, 0.4 + 0.5 * blink))
