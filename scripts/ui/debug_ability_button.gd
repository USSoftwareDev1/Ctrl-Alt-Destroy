extends Button
## Debug tool: uses one ability (default: the test ability Entropy Pulse) on
## the selected sector (Systems screen) of the country selected on the world
## map.
##
## UI only: the ability is used through Abilities.use() with force = true,
## so its requirements (required upgrade, influence, cooldown, costs) are
## skipped. Its effect is the real gameplay effect, so modifiers such as
## Resilience still apply; the tooltip shows its base damage and the
## adjusted damage separately. Disabled until a country and a sector are
## selected.

## The world map whose selected country is targeted (WorldMap node).
@export var map: Control
## The Systems screen's sector grid whose selected sector is targeted.
@export var sectors: Control
## The ability to use (an id from data/abilities/abilities.json).
@export var ability_id: String = "entropy_pulse"

var _abilities: Node
var _world: Node


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	_abilities = get_node_or_null(^"/root/Abilities")
	_world = get_node_or_null(^"/root/WorldState")
	var d = _abilities.get_definition(ability_id) if _abilities else null
	if map == null or sectors == null or d == null:
		disabled = true
		text = "Use %s" % ability_id
		push_warning("DebugAbilityButton: missing map, sector grid or ability '%s'" % ability_id)
		return
	text = "Use %s on selected sector" % d.name
	pressed.connect(_apply)
	map.region_selected.connect(func(_id): _refresh())
	sectors.sector_selected.connect(func(_id): _refresh())
	if _world:
		_world.sector_changed.connect(func(_c, _s, _h): _refresh())
		_world.world_reset.connect(_refresh)
	_refresh()


func _apply() -> void:
	_abilities.use(ability_id, map.selected_region_id, sectors.selected_sector_id, true)


func _refresh() -> void:
	var cid: String = map.selected_region_id
	var sid: StringName = sectors.selected_sector_id
	disabled = cid == "" or sid == &""
	if cid == "":
		tooltip_text = "Debug: select a country on the map first"
	elif sid == &"":
		tooltip_text = "Debug: click a sector bar on the Systems screen first"
	else:
		var d = _abilities.get_definition(ability_id)
		var s = _world.get_country(cid).get_sector(sid)
		tooltip_text = "Debug: %s on %s's %s (requirements skipped)\n%s" % [
			d.name, map.get_data().get_region(cid).name if map.get_data() else cid,
			_world.get_sector_name(sid), damage_text(_abilities, ability_id, cid, sid, s.resilience)]


## "Base damage: 10\nAfter Resilience 20%: 8" — the two damage lines shown in
## ability tooltips (shared with the Systems screen's ability button).
static func damage_text(abilities: Node, id: String, country_id: String, sector_id: StringName, resilience: float) -> String:
	return "Base damage: %s\nAfter Resilience %s%%: %s" % [
		_num(abilities.get_base_damage(id)), _num(resilience),
		_num(abilities.get_adjusted_damage(id, country_id, sector_id))]


static func _num(v: float) -> String:
	return str(int(v)) if v == roundf(v) else str(snappedf(v, 0.01))
