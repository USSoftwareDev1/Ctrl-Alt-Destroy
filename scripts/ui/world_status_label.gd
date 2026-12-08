extends Label
## Systems screen: one line on the state of the world's catastrophes, e.g.
##   "Strategic Crisis 40   World events: Brinkmanship 71 h, Cascade Failure 12 h"
##
## UI only: reads WorldState's meters and Abilities' active world events.
## Hidden while every meter is 0 and no world event is active. Hover for each
## world event's description.

## Text while nothing is happening (shown only if show_when_calm).
@export var calm_text: String = "World: calm"
@export var show_when_calm: bool = false

var _world: Node
var _abilities: Node


func _ready() -> void:
	_world = get_node_or_null(^"/root/WorldState")
	_abilities = get_node_or_null(^"/root/Abilities")
	mouse_filter = Control.MOUSE_FILTER_PASS
	if _world == null or _abilities == null:
		set_process(false)
		visible = false


func _process(_delta: float) -> void:
	if is_visible_in_tree() or not visible:
		refresh()


## Rebuilds the line from the current meters and world events.
func refresh() -> void:
	var parts := PackedStringArray()
	for mid in _world.get_meter_ids():
		var v: float = _world.get_meter(mid)
		if v > 0.0:
			parts.append("%s %d" % [_world.get_meter_definition(mid).name, roundi(v)])
	var events: Array = _abilities.get_world_events()
	if not events.is_empty():
		# Non-breaking space between number and unit, so "72 h" never wraps apart.
		parts.append("World events: " + ", ".join(events.map(func(e): return "%s %d%sh" % [e.name, e.remaining, char(160)])))
	var calm := parts.is_empty()
	var txt := calm_text if calm else "   ".join(parts)
	if text != txt:
		text = txt
		tooltip_text = "\n".join(events.map(func(e): return "%s: %s" % [e.name, _abilities.get_world_event_definition(e.effect_id).get("description", "")]))
	var want := show_when_calm or not calm
	if visible != want:
		visible = want
