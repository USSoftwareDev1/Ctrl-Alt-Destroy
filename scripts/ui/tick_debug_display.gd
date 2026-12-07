extends Label
## Debug display: total number of simulation ticks since the game started.
##
## Display only: reads SimClock.ticks_since_start and refreshes on every
## sim_tick. Hide it by unticking Visible on the node, or change the wording
## with text_format.

## Text shown; %d is replaced by the tick count.
@export var text_format: String = "DEBUG  ticks since start: %d"

var _clock: Node


func _ready() -> void:
	_clock = get_node_or_null(^"/root/SimClock")
	if _clock == null:
		text = ""
		push_warning("TickDebugDisplay: SimClock autoload not found")
		return
	_clock.sim_tick.connect(_on_sim_tick)
	_refresh()


func _on_sim_tick(_day: int, _hour: int, _total_hours: int) -> void:
	_refresh()


func _refresh() -> void:
	text = text_format % _clock.ticks_since_start
