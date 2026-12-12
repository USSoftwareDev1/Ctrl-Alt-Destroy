extends CanvasLayer
## Phase 23: the stolen AI's instability made visible. Presentation only: it
## reads the AI's Volatility (Player state) and listens for malfunctions;
## it never changes anything.
##
## Volatility below calm_below shows nothing; above it, faint colour
## fringing, a violet edge haze and rare tearing lines grow toward 100. Each
## malfunction plays a short glitch burst and a small shake of the interface.
## Reduced motion keeps only the static haze. Hidden under test scripts
## unless CAD_MOTION=1, so screenshots and pixel tests stay deterministic.

const SHADER := preload("res://scripts/ui/fx/ai_instability.gdshader")

## Volatility at which the effect starts (0–100).
@export var calm_below: float = 35.0
## Seconds a malfunction burst lasts.
@export var burst_seconds: float = 0.7

var shake_target: Control
var _rect: ColorRect
var _mat: ShaderMaterial
var _player: Node
var _burst := 0.0
var _enabled := true


func _ready() -> void:
	layer = 110   # under the CRT overlay (120), over the interface
	_rect = ColorRect.new()
	_rect.name = "InstabilityRect"
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_rect.material = _mat
	_rect.visible = false
	add_child(_rect)
	_enabled = DisplayServer.get_name() != "headless" and (not OS.get_cmdline_args().has("--script") or OS.get_environment("CAD_MOTION") == "1")
	_player = get_node_or_null(^"/root/Player")
	if _player and _player.has_signal("malfunction_occurred"):
		_player.malfunction_occurred.connect(func(_r): play_burst())


## Effect strength for a Volatility value (0 below calm_below, up to 1 at 100).
func intensity_for(volatility: float) -> float:
	return clampf((volatility - calm_below) / maxf(1.0, 100.0 - calm_below), 0.0, 1.0)


func play_burst() -> void:
	_burst = 1.0
	if shake_target and not UiMotion.reduced():
		UiMotion.shake(shake_target, 5.0)


func _process(delta: float) -> void:
	var vol := 0.0
	if _player and _player.has_method("get_state") and _player.get_state() != null:
		vol = float(_player.get_state().volatility)
	var k := intensity_for(vol)
	_burst = maxf(0.0, _burst - delta / maxf(0.05, burst_seconds))
	var on := _enabled and (k > 0.0 or _burst > 0.0)
	if _rect.visible != on:
		_rect.visible = on
	if on:
		_mat.set_shader_parameter(&"intensity", k)
		_mat.set_shader_parameter(&"burst", _burst * _burst)
		_mat.set_shader_parameter(&"motion", 0.0 if UiMotion.reduced() else 1.0)
