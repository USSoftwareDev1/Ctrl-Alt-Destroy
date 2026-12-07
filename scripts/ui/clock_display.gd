extends Label
## Shows the simulation clock's current day and hour, for example "Day 1, Hour 00".
##
## Display only: it reads the SimClock autoload and updates when the clock's
## time_changed signal fires. It never changes the clock.

var _clock: Node


func _ready() -> void:
	_clock = get_node_or_null(^"/root/SimClock")
	if _clock == null:
		text = ""
		push_warning("ClockDisplay: SimClock autoload not found")
		return
	_clock.time_changed.connect(_on_time_changed)
	_refresh()


func _on_time_changed(_day: int, _hour: int) -> void:
	_refresh()


func _refresh() -> void:
	text = _clock.get_time_label()
