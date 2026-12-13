extends ColorRect
## A slowly turning holographic globe (Phase 23), drawn by globe.gdshader from
## assets/world_mask.png. Keep it square. Follows reduced motion.

const SHADER := preload("res://scripts/ui/fx/globe.gdshader")
const MASK := preload("res://assets/world_mask.png")

@export var brightness := 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.WHITE
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("land_mask", MASK)
	m.set_shader_parameter("accent", UiTokens.CYAN)
	m.set_shader_parameter("dim", UiTokens.CYAN_DIM)
	m.set_shader_parameter("brightness", brightness)
	material = m
	_apply()
	var s := get_node_or_null(^"/root/UiSettings")
	if s:
		s.changed.connect(func(_k, _v): _apply())


func _apply() -> void:
	var s := get_node_or_null(^"/root/UiSettings")
	(material as ShaderMaterial).set_shader_parameter("time_scale", 0.15 if s and s.reduced_motion() else 1.0)


## Marks a point on the globe with a red pulse (lon, lat in degrees);
## Vector2(-999, 0) clears it.
func set_marker(lon_lat: Vector2) -> void:
	(material as ShaderMaterial).set_shader_parameter("marker_lonlat", lon_lat)
