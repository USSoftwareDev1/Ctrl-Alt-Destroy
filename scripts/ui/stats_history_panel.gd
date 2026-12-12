extends Control
## Campaign statistics (Phase 23, Step 445): a modal screen of line charts
## covering the whole campaign so far, one sample per simulated day, from the
## StatsHistory recorder. Six charts: Global collapse and stability, global
## AI influence, opposition awareness and trace, Data, Exposure and AI
## Integrity, opposition Defense Budget. Hover a chart for a day's values.
## StatsHistoryPanel.open_in(parent). Escape or Close closes it.

const T := preload("res://scripts/ui/design/ui_tokens.gd")
const M := preload("res://scripts/ui/design/ui_motion.gd")
const CHART := preload("res://scripts/ui/components/line_chart.gd")
const SELF_PATH := "res://scripts/ui/stats_history_panel.gd"

var charts: Array = []
var _panel: PanelContainer


static func open_in(parent: Node) -> Control:
	var p: Control = load(SELF_PATH).new()
	p.name = "StatsHistoryPanel"
	parent.add_child(p)
	return p


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.01, 0.02, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_panel = PanelContainer.new()
	_panel.theme_type_variation = &"ModalPanel"
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 14)
	_panel.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	head.add_child(T.label("CAMPAIGN STATISTICS", 24, T.TEXT_BRIGHT, "display_bold"))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var hist := get_node_or_null(^"/root/StatsHistory")
	var n: int = hist.samples.size() if hist else 0
	head.add_child(T.label("%d DAILY SAMPLES" % n, 12, T.CYAN_DIM.lightened(0.3), "mono"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 14)
	grid.add_theme_constant_override(&"v_separation", 14)
	v.add_child(grid)
	var defs := [
		["Global collapse / stability", [["Collapse", "collapse", T.RED], ["Stability", "stability", T.TEAL]], "", 0.0, 100.0],
		["Global AI influence", [["Influence", "influence", T.VIOLET]], "%", 0.0, 100.0],
		["Awareness / trace", [["Awareness", "awareness", T.AMBER], ["Trace", "trace", T.RED]], "%", 0.0, 100.0],
		["Data", [["Data", "data", T.CYAN]], "", 0.0, 0.0],
		["Exposure / AI Integrity", [["Exposure", "exposure", T.RED], ["Integrity", "integrity", T.CYAN]], "", 0.0, 0.0],
		["Opposition Defense Budget", [["Budget", "budget", T.AMBER]], "", 0.0, 0.0],
	]
	for d in defs:
		var c := Control.new()
		c.set_script(CHART)
		c.custom_minimum_size = Vector2(400, 230)
		var ss := []
		for s in d[1]:
			ss.append({"label": s[0], "color": s[2], "points": hist.series(s[1]) if hist else []})
		grid.add_child(c)
		c.set_data(d[0], ss, d[2], d[3], d[4])
		charts.append(c)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(foot)
	var close_b := Button.new()
	close_b.name = "CloseButton"
	close_b.text = "Close"
	close_b.custom_minimum_size = Vector2(160, 0)
	close_b.pressed.connect(queue_free)
	foot.add_child(close_b)
	(func(): _panel.position = ((size - _panel.size) / 2.0).round()).call_deferred()
	M.fade_in(self, M.STANDARD)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		queue_free()
