extends TextureRect
## A rendered 3D icon (Phase 23, third pass): shows an upgrade or ability
## icon from res://assets/icons/, recoloured to a tint (the scheme accent or a
## group colour) by fx/icon_tint.gdshader. locked greys it out; glow lifts its
## light for hover and selection. Presentation only.

const UPGRADES := "res://assets/icons/upgrades/%s.png"
const ABILITIES := "res://assets/icons/abilities/%s.png"
const ARCHETYPES := "res://assets/icons/archetypes/%s.png"
const SHADER := preload("res://scripts/ui/fx/icon_tint.gdshader")

var tint := Color(0.24, 0.86, 0.95):
	set(v):
		tint = v
		_param(&"tint", v)
var locked := 0.0:
	set(v):
		locked = v
		_param(&"locked", v)
var glow := 0.0:
	set(v):
		glow = v
		_param(&"glow", v)

var _mat: ShaderMaterial


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	material = _mat
	tint = UiTokens.CYAN


func _param(n: StringName, v: Variant) -> void:
	if _mat:
		_mat.set_shader_parameter(n, v)


## The icon texture for an upgrade, ability or archetype id (null if none).
static func icon_for(kind: String, id: String) -> Texture2D:
	var path: String = (UPGRADES if kind == "upgrade" else (ABILITIES if kind == "ability" else ARCHETYPES)) % id
	return load(path) if ResourceLoader.exists(path) else null


## Convenience: a new icon view for an id.
static func make(kind: String, id: String, px: float = 64.0) -> TextureRect:
	var v = load("res://scripts/ui/components/icon_view.gd").new()
	v.texture = icon_for(kind, id)
	v.custom_minimum_size = Vector2(px, px)
	return v
