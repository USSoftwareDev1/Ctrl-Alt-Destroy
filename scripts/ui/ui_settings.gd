extends Node
## Presentation settings (Phase 23), autoload "UiSettings". Pure presentation:
## nothing here touches the simulation.
##
##   skip_boot      skip the boot sequence at start-up (Step 433)
##   crt            the optional CRT scanline overlay (Step 434)
##   reduced_motion shorter/no animations, frozen backdrops (Step 449)
##   text_scale     interface scale for readability (Step 448)
##   palette        map palette: "standard", "deuteranopia", "protanopia",
##                  "tritanopia", "high_contrast" (Step 447)
##   atmosphere     strength of atmospheric effects 0..1 (urgency tint,
##                  distortion, glow)
##   developer      show developer tools (debug buttons, tick counter)
##   scheme         interface colour scheme (UiSchemes id: cyan, phosphor,
##                  crimson, ember, arctic). Changing it rebuilds the theme and
##                  reloads the current screen so every panel takes it.
##   tutorial_prompts  Phase 24: tutorial objectives in new campaigns (Step 464)
##
## Saved to user://ui_settings.cfg. Also owns the screen-wide overlay layer
## (CRT) so every scene gets it.

signal changed(key: String, value: Variant)

const SETTINGS_PATH := "user://ui_settings.cfg"
const DEFAULTS := {
	"skip_boot": false,
	"crt": true,
	"reduced_motion": false,
	"text_scale": 1.0,
	"palette": "standard",
	"atmosphere": 1.0,
	"developer": false,
	"scheme": "cyan",
	"tutorial_prompts": true,
}
## The scheme baked into themes/extinction_theme.tres (no rebuild needed).
const BAKED_SCHEME := "cyan"
const THEME_PATH := "res://themes/extinction_theme.tres"
const TEXT_SCALES := [0.9, 1.0, 1.15, 1.3]
const PALETTES := ["standard", "deuteranopia", "protanopia", "tritanopia", "high_contrast"]
const PALETTE_LABELS := {"standard": "Standard", "deuteranopia": "Deuteranopia (red-green)", "protanopia": "Protanopia (red-green)", "tritanopia": "Tritanopia (blue-yellow)", "high_contrast": "High contrast"}

var values := DEFAULTS.duplicate()
## "" = never save (tests).
var settings_path := SETTINGS_PATH
var _overlay_layer: CanvasLayer
var _crt: ColorRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_cmdline_args().has("--script"):
		settings_path = ""   # tests never read or write the player's settings
		_test_motion_off = OS.get_environment("CAD_MOTION") != "1"
	load_settings()
	_build_overlay()
	_apply_all()
	_ready_done = true


func get_value(key: String) -> Variant:
	return values.get(key, DEFAULTS.get(key))


func set_value(key: String, v: Variant, save := true) -> void:
	values[key] = v
	_apply(key)
	changed.emit(key, v)
	if save:
		save_settings()


## Under test scripts motion is reduced (deterministic UI) unless the
## environment variable CAD_MOTION=1 asks for it (screenshot scripts).
var _test_motion_off := false
var _ready_done := false
var _theme_scheme := BAKED_SCHEME


func reduced_motion() -> bool:
	return _test_motion_off or bool(get_value("reduced_motion"))


func atmosphere() -> float:
	return clampf(float(get_value("atmosphere")), 0.0, 1.0)


func developer() -> bool:
	return bool(get_value("developer"))


func load_settings() -> void:
	values = DEFAULTS.duplicate()
	if settings_path == "":
		return
	var cfg := ConfigFile.new()
	if cfg.load(settings_path) != OK:
		return
	for k in DEFAULTS:
		values[k] = cfg.get_value("ui", k, DEFAULTS[k])


func save_settings() -> void:
	if settings_path == "":
		return
	var cfg := ConfigFile.new()
	for k in values:
		cfg.set_value("ui", k, values[k])
	cfg.save(settings_path)


func reset_to_defaults() -> void:
	for k in DEFAULTS:
		set_value(k, DEFAULTS[k], false)
	save_settings()


func _build_overlay() -> void:
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.name = "ScreenOverlay"
	_overlay_layer.layer = 120
	add_child(_overlay_layer)
	_crt = ColorRect.new()
	_crt.name = "CRT"
	_crt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/ui/fx/crt.gdshader")
	_crt.material = mat
	_overlay_layer.add_child(_crt)


func _apply_all() -> void:
	for k in values:
		_apply(k)


func _apply(key: String) -> void:
	match key:
		"scheme":
			_apply_scheme()
		"crt":
			if _crt:
				_crt.visible = bool(values.crt) and DisplayServer.get_name() != "headless" and not _test_motion_off   # test scripts see clean pixels
		"reduced_motion":
			if _crt:
				(_crt.material as ShaderMaterial).set_shader_parameter("time_scale", 0.0 if reduced_motion() else 1.0)
		"text_scale":
			var s := float(values.text_scale)
			if get_tree() and get_tree().root:
				get_tree().root.content_scale_factor = clampf(s, 0.75, 1.5)


## Loads the colour scheme into the palette and, if it isn't the one baked
## into the project theme, builds a matching theme for the whole window. After
## start-up, the current screen is reloaded so code-built panels take the new
## colours too (game state lives in autoloads, so nothing is lost).
func _apply_scheme() -> void:
	var id := String(values.get("scheme", "cyan"))
	var tokens := preload("res://scripts/ui/design/ui_tokens.gd")
	tokens.apply_scheme(id)
	if tokens.scheme == _theme_scheme and (_ready_done or tokens.scheme == BAKED_SCHEME):
		return
	_theme_scheme = tokens.scheme
	var tree := get_tree()
	if tree == null or tree.root == null:
		return
	# Rebuild the shared theme resource in place: the project theme and every
	# scene that names themes/extinction_theme.tres use this same instance.
	var shared: Theme = load(THEME_PATH)
	var built: Theme = load("res://scripts/ui/design/theme_builder.gd").make()
	shared.clear()
	shared.merge_with(built)
	shared.default_font = built.default_font
	shared.default_font_size = built.default_font_size
	shared.emit_changed()
	if _ready_done and tree.current_scene and tree.current_scene.scene_file_path != "":
		tree.reload_current_scene.call_deferred()
