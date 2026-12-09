extends Label
## Shows the global collapse percentage in the header, separately from global
## stability, e.g. "Global collapse  19.6%".
##
## Display only: reads WorldState.get_global_collapse(), a derived statistic
## (the population-weighted average of every country's collapse score), and
## never changes it. Updates on every simulation tick, when a country's values
## change, and when the world is reset.

## Text shown; %s is replaced by the formatted value.
@export var text_format: String = "Global collapse  %s%%"
@export var value_format: String = "%.1f"

var _world: Node


func _ready() -> void:
	_world = get_node_or_null(^"/root/WorldState")
	if _world == null:
		text = ""
		push_warning("GlobalCollapseDisplay: WorldState autoload not found")
		return
	tooltip_text = "Global collapse: every country's collapse score averaged, weighted by population weight. A country's score blends its instability (100 − stability) and its Crisis Pressure half and half; a collapsed country counts as 100. Measured from the world as it was when the campaign began: a calm start is 0%, total collapse 100%. It falls again as countries recover."
	mouse_filter = Control.MOUSE_FILTER_PASS
	_world.world_reset.connect(_refresh)
	_world.crisis_stage_changed.connect(func(_c, _o, _n): _refresh())
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): _refresh())
	_refresh()


func _refresh() -> void:
	var t := text_format % (value_format % _world.get_global_collapse())
	if text != t:
		text = t
