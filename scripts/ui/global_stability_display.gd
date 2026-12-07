extends Label
## Shows global stability in the header, e.g. "Global stability  56.8".
##
## Display only: reads WorldState.get_global_stability() and never changes it.
## Updates when WorldState announces a change, when the world is reset, and on
## every simulation tick.

## Text shown; %s is replaced by the formatted value.
@export var text_format: String = "Global stability  %s"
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
	_world.global_stability_changed.connect(func(_v): _refresh())
	_world.world_reset.connect(_refresh)
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): _refresh())
	_refresh()


func _refresh() -> void:
	text = text_format % (value_format % _world.get_global_stability())
