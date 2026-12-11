extends Node
## The endgame (Phase 17, Steps 344–355), the "Endgame" autoload.
##
## Step 344: the endgame begins the first time normalised Global Collapse
## (WorldState.get_global_collapse) exceeds the threshold (75%, checked every
## simulated hour) and stays on for the rest of the campaign (signal
## endgame_started, once). It unlocks the final research tier (upgrades with
## requires_endgame) and the opposition's Final Intervention technology.
##
## Steps 351–353: the Final Directive ability starts the player's final
## victory countdown. From then on, every simulated hour victory progress
## (0–100%) rises while every victory condition holds and falls while any
## fails (data/rules/endgame.json: conditions in the event-condition format,
## rates). At 100% it emits victory_conditions_met once and holds; it never
## ends the game: the GameOutcomeManager (Phase 18) decides the ending.
##
## Step 354: the opposition's Final Intervention countdown (the Step 261
## technology, extended rather than duplicated) can only be researched during
## the endgame; its completion is relayed as opposition_countdown_completed.

## Phase 20: the fields a saved game stores (see SaveManager).
const SAVE_FIELDS := ["active", "started_time", "directive_active", "victory_progress", "victory_reached", "_last_met"]

const DATA_PATH := "res://data/rules/endgame.json"

signal endgame_started()
signal final_directive_started()
signal victory_progress_changed(value: float, conditions_met: bool)
## Once, when victory progress reaches 100% (the GameOutcomeManager ends the game).
signal victory_conditions_met()
## Relayed from the opposition's Final Intervention (the GameOutcomeManager ends the game).
signal opposition_countdown_completed()

var threshold := 75.0
var progress_per_hour := 0.6
var decay_per_hour := 1.2
var conditions: Array = []
var condition_labels: Array = []

var active := false
var started_time := ""
var directive_active := false
var victory_progress := 0.0
var victory_reached := false
var _last_met := false
var _world: Node
var _clock: Node


func _ready() -> void:
	_world = get_node_or_null(^"/root/WorldState")
	_clock = get_node_or_null(^"/root/SimClock")
	load_file(DATA_PATH)
	if _clock:
		_clock.sim_tick.connect(func(_d, _h, _t): tick())
	var ab := get_node_or_null(^"/root/Abilities")
	if ab:
		ab.ability_used.connect(func(id, _c, _s, _x): _on_ability_used(id))
	var opp := get_node_or_null(^"/root/Opposition")
	if opp:
		opp.endgame_countdown_completed.connect(func(): opposition_countdown_completed.emit())
	var player := get_node_or_null(^"/root/Player")
	if player:
		player.player_reset.connect(reset)


func load_file(path: String) -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(d) != TYPE_DICTIONARY:
		push_error("Endgame: cannot read %s" % path)
		return
	threshold = float(d.get("global_collapse_threshold", 75.0))
	progress_per_hour = maxf(0.0, float(d.get("victory_progress_per_hour", 0.6)))
	decay_per_hour = maxf(0.0, float(d.get("victory_decay_per_hour", 1.2)))
	conditions = []
	condition_labels = []
	for c in d.get("victory_conditions", []):
		conditions.append(c.duplicate(true))
		condition_labels.append(String(c.get("label", c.get("stat", ""))))


## Every simulated hour: the endgame trigger, then victory progress.
func tick() -> void:
	if not active and _world and _world.get_global_collapse() > threshold:
		begin()
	if directive_active and not victory_reached:
		var met := are_conditions_met()
		var before := victory_progress
		victory_progress = clampf(victory_progress + (progress_per_hour if met else -decay_per_hour), 0.0, 100.0)
		if not is_equal_approx(before, victory_progress) or met != _last_met:
			victory_progress_changed.emit(victory_progress, met)
		_last_met = met
		if victory_progress >= 100.0:
			victory_reached = true
			_post("endgame", "FINAL DIRECTIVE COMPLETE: every victory condition was sustained.")
			victory_conditions_met.emit()


## Starts the endgame (once per campaign).
func begin() -> bool:
	if active:
		return false
	active = true
	started_time = _clock.get_time_label() if _clock else ""
	_post("endgame", "ENDGAME: Global Collapse has passed %s%%. The final protocols are open to both sides." % _n(threshold))
	var ev := get_node_or_null(^"/root/EventManager")
	if ev and ev.has_method("queue_notice_popup"):
		ev.queue_notice_popup("ENDGAME", "The endgame has begun", "Global Collapse has passed %s%%. Your final research tier is unlocked, and the coalition can now prepare its Final Intervention." % _n(threshold), true)
	endgame_started.emit()
	return true


func is_active() -> bool:
	return active


func _on_ability_used(id: String) -> void:
	var ab := get_node_or_null(^"/root/Abilities")
	var d = ab.get_definition(id) if ab else null
	if d and d.starts_final_directive:
		start_final_directive()


## Step 351: the player's final victory countdown begins (once per campaign).
func start_final_directive() -> bool:
	if directive_active or not active:
		return false
	directive_active = true
	_last_met = are_conditions_met()
	_post("endgame", "FINAL DIRECTIVE issued. Hold every victory condition until progress reaches 100%.")
	final_directive_started.emit()
	return true


## Whether every victory condition holds now.
func are_conditions_met() -> bool:
	return get_condition_states().all(func(x): return x)


## Each condition's state now, in data order.
func get_condition_states() -> Array:
	var ev := get_node_or_null(^"/root/EventManager")
	return conditions.map(func(c): return ev.is_condition_met(c) if ev else false)


## Hours left at the current rate (if conditions hold from now on).
func get_hours_to_victory() -> int:
	return 0 if progress_per_hour <= 0.0 else ceili((100.0 - victory_progress) / progress_per_hour - 1e-9)


## The two final countdowns for display (Step 355): {"directive": {...} or {},
## "intervention": {"hours_left"} or {}}.
func get_countdowns() -> Dictionary:
	var out := {"directive": {}, "intervention": {}}
	if directive_active:
		out.directive = {"progress": victory_progress, "met": are_conditions_met(), "states": get_condition_states(), "labels": condition_labels.duplicate(), "hours_left": get_hours_to_victory(), "complete": victory_reached}
	var opp := get_node_or_null(^"/root/Opposition")
	var left: int = opp.get_endgame_hours_left() if opp else -1
	if left >= 0:
		out.intervention = {"hours_left": left}
	return out


func reset() -> void:
	active = false
	started_time = ""
	directive_active = false
	victory_progress = 0.0
	victory_reached = false
	_last_met = false


## Save state (pending).
func get_state() -> Dictionary:
	return {"active": active, "started_time": started_time, "directive_active": directive_active, "victory_progress": victory_progress, "victory_reached": victory_reached}


func restore_state(d: Dictionary) -> void:
	active = bool(d.get("active", false))
	started_time = String(d.get("started_time", ""))
	directive_active = bool(d.get("directive_active", false))
	victory_progress = float(d.get("victory_progress", 0.0))
	victory_reached = bool(d.get("victory_reached", false))


func _post(kind: String, text: String) -> void:
	var intel := get_node_or_null(^"/root/Intel")
	if intel and intel.has_method("post"):
		intel.post(kind, text)


static func _n(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else str(snappedf(v, 0.1))
