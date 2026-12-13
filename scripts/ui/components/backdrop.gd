extends ColorRect
## The workstation backdrop (Phase 23): a full-rect ColorRect running
## backdrop.gdshader. Follows reduced motion (frozen) and, during a campaign,
## warms its vignette with urgency (presentation only, read from the game).

const SHADER := preload("res://scripts/ui/fx/backdrop.gdshader")

## Follow the campaign's urgency (alert stage, collapse, endgame).
@export var follow_urgency := false
var urgency := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	show_behind_parent = false
	var m := ShaderMaterial.new()
	m.shader = SHADER
	# colour scheme: base, depth and accent follow the palette
	var b := UiTokens.BG
	b.a = 1.0
	var d := UiTokens.BG_DEEP.darkened(0.4)
	d.a = 1.0
	m.set_shader_parameter("base_color", b)
	m.set_shader_parameter("deep_color", d)
	m.set_shader_parameter("accent", UiTokens.CYAN)
	material = m
	_apply_motion()
	var s := get_node_or_null(^"/root/UiSettings")
	if s:
		s.changed.connect(func(_k, _v): _apply_motion())


func _apply_motion() -> void:
	var s := get_node_or_null(^"/root/UiSettings")
	(material as ShaderMaterial).set_shader_parameter("time_scale", 0.0 if s and s.reduced_motion() else 1.0)


func _process(delta: float) -> void:
	if not follow_urgency:
		return
	var target := get_urgency()
	urgency = move_toward(urgency, target, delta * 0.2)
	(material as ShaderMaterial).set_shader_parameter("urgency", urgency)


## 0 calm .. 1 critical, from the alert stage, trace progress and the endgame,
## scaled by the atmosphere setting.
static func get_urgency() -> float:
	var tree := Engine.get_main_loop() as SceneTree
	var root := tree.root
	var u := 0.0
	var opp := root.get_node_or_null(^"Opposition")
	if opp and opp.get_state():
		u = maxf(u, float(opp.get_state().alert_stage) / 5.0 * 0.6)
		u = maxf(u, float(opp.get_state().trace_progress) / 100.0)
	var eg := root.get_node_or_null(^"Endgame")
	if eg and eg.is_active():
		u = maxf(u, 0.7)
	var s := root.get_node_or_null(^"UiSettings")
	return clampf(u, 0.0, 1.0) * (s.atmosphere() if s else 1.0)
