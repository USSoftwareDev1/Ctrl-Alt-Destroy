extends Label
## Shows global stability in the header, e.g. "Global stability  56.8".
##
## Display only: reads WorldState.get_global_stability() and never changes it.
## Updates when WorldState announces a change, when the world is reset, and on
## every simulation tick.

## Text shown; %s is replaced by the formatted value.
@export var text_format: String = "%s"
## How the value is written (one decimal place by default).
@export var value_format: String = "%.1f"

var _world: Node


func _ready() -> void:
	_world = get_node_or_null(^"/root/WorldState")
	if _world == null:
		text = ""
		push_warning("GlobalStabilityDisplay: WorldState autoload not found")
		return
	tooltip_text = "Average social stability of all countries, weighted by population weight"
	mouse_filter = Control.MOUSE_FILTER_PASS
	# visual-first pass: a ring gauge with a glyph says what this is
	_ring = preload("res://scripts/ui/components/ring_gauge.gd").new()
	_ring.name = "Ring"
	_ring.glyph = "stability"
	_ring.color = UiTokens.TEAL
	_ring.position = Vector2(-36, (size.y - 28.0) / 2.0)
	add_child(_ring)
	_world.global_stability_changed.connect(func(_v): _refresh())
	_world.world_reset.connect(_refresh)
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): _refresh())
	_refresh()


var _ring: Control


func _refresh() -> void:
	if _ring:
		_ring.value = _world.get_global_stability()
		_ring.position.y = (size.y - 28.0) / 2.0
		_place_ring.call_deferred()
	text = text_format % (value_format % _world.get_global_stability())


# The ring sits just left of the number, whatever the text alignment.
func _place_ring() -> void:
	if _ring == null:
		return
	var f := get_theme_font(&"font")
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size(&"font_size")).x
	var x := -36.0
	if horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		x = size.x - tw - 36.0
	elif horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
		x = (size.x - tw) / 2.0 - 36.0
	_ring.position = Vector2(x, (size.y - 28.0) / 2.0)
