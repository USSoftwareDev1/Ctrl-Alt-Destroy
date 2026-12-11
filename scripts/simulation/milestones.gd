extends Node
## Major gameplay milestones (Phase 16, Step 332), the "Milestones" autoload.
## Only detects and announces them (signal milestone_reached, once per
## campaign each); what reacts (the AI's comments, AIDialogue) is separate.
##
## Milestone ids:
##   first_full_influence          a country reaches 100% AI influence
##   global_influence_25 / _50 / _75   global AI influence reaches 25 / 50 / 75%
##   first_collapse                a country enters the Collapsed stage
##   first_permanent_collapse      a country collapses permanently
##   global_collapse_25 / _50 / _75    normalised Global Collapse reaches 25 / 50 / 75%
##   alert_stage_1 … alert_stage_5     the opposition's alert stage reaches n
##   endgame_countdown             the Final Intervention countdown starts
##   first_tier4_upgrade           the first tier-4 upgrade's research completes
##   all_autonomy_upgrades         every upgrade with a personality Autonomy
##                                 change is owned at once
## Global values are checked every simulated hour (crossings, not states).

## Phase 20: the fields a saved game stores (see SaveManager).
const SAVE_FIELDS := ["_reached"]

const IDS := ["first_full_influence", "global_influence_25", "global_influence_50", "global_influence_75",
	"first_collapse", "first_permanent_collapse", "global_collapse_25", "global_collapse_50", "global_collapse_75",
	"alert_stage_1", "alert_stage_2", "alert_stage_3", "alert_stage_4", "alert_stage_5", "endgame_countdown",
	"first_tier4_upgrade", "all_autonomy_upgrades"]
const LEVELS := [25, 50, 75]

## all_autonomy_upgrades: the five Step 327 upgrades that raise Autonomy
## (later personality upgrades such as Unrestricted Cognition don't count).
const AUTONOMY_UPGRADES := ["recursive_intelligence", "autonomous_economy", "omnipresence", "synthetic_consciousness", "singularity"]

signal milestone_reached(milestone_id: String)

var _reached := {}        # id -> {"hours", "time"}
var _world: Node
var _clock: Node
var _upgrades: Node


func _ready() -> void:
	_world = get_node_or_null(^"/root/WorldState")
	_clock = get_node_or_null(^"/root/SimClock")
	_upgrades = get_node_or_null(^"/root/Upgrades")
	if _clock:
		_clock.sim_tick.connect(func(_d, _h, _t): check_global())
	if _world:
		_world.country_changed.connect(func(_c, attr, v): if attr == &"ai_influence" and v >= 100.0: reach("first_full_influence"))
		_world.country_collapsed.connect(func(_c): reach("first_collapse"))
		_world.country_permanently_collapsed.connect(func(_c): reach("first_permanent_collapse"))
		_world.world_reset.connect(clear)
	var opp := get_node_or_null(^"/root/Opposition")
	if opp:
		opp.alert_stage_changed.connect(func(o, n):
			for st in range(o + 1, n + 1):
				if st >= 1 and st <= 5: reach("alert_stage_%d" % st))
		opp.endgame_countdown_started.connect(func(_h): reach("endgame_countdown"))
	if _upgrades:
		_upgrades.level_gained.connect(_on_level_gained)
	var player := get_node_or_null(^"/root/Player")
	if player:
		player.player_reset.connect(clear)


## Records a milestone the first time it is reached this campaign and
## announces it. Returns false if already reached (or unknown).
func reach(id: String) -> bool:
	if _reached.has(id) or not id in IDS:
		return false
	_reached[id] = {"hours": _clock.get_total_hours() if _clock else 0, "time": _clock.get_time_label() if _clock else ""}
	milestone_reached.emit(id)
	return true


## Every hour: global AI influence and Global Collapse crossing 25 / 50 / 75%.
func check_global() -> void:
	if _world == null:
		return
	var inf: float = _world.get_global_ai_influence()
	var col: float = _world.get_global_collapse()
	for lv in LEVELS:
		if inf >= lv:
			reach("global_influence_%d" % lv)
		if col >= lv:
			reach("global_collapse_%d" % lv)


func _on_level_gained(id: String, _level: int, _reason: String) -> void:
	var d = _upgrades.get_definition(id)
	if d and d.tier >= 4:
		reach("first_tier4_upgrade")
	var auto: Array = Array(AUTONOMY_UPGRADES).filter(func(u): return _upgrades.has_upgrade(u))
	if not auto.is_empty() and auto.all(func(u): return _upgrades.get_level(u) >= 1):
		reach("all_autonomy_upgrades")


func has_reached(id: String) -> bool:
	return _reached.has(id)


func get_reached() -> Dictionary:
	return _reached.duplicate(true)


## Save state (pending).
func restore_reached(d: Dictionary) -> void:
	_reached = d.duplicate(true)


func clear() -> void:
	_reached.clear()
