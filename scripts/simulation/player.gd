extends Node
## Keeps the player's stolen AI state for the whole game.
##
## Registered as the autoload "Player", so it is created once when the game
## starts and lives until it quits: switching screens, rebuilding the
## interface or reloading scenes never replaces it. It holds exactly one
## PlayerState, which starts at the initial values in config/player_config.tres.
##
## Income: every simulated hour (SimClock.sim_tick) adds data_per_hour Data
## (1 by default, set in config/player_config.tres). It is driven only by the
## simulation tick, never by frames or real time, so pausing stops it and
## 1×, 2× and 4× give exactly the same Data for the same number of hours.
##
## History: every change to a resource, whatever made it, is added to a
## ResourceHistory log with the simulation time (day, hour, total hours) and
## the reason given for it (e.g. "Hourly income", "Debug panel"). The log
## keeps the newest history_limit entries (config/player_config.tres) and can
## also print each change to the Output panel. reset() starts a new, empty log.
##
## Pure simulation code, no interface.

const PLAYER_STATE := preload("res://scripts/simulation/player_state.gd")
const RESOURCE_HISTORY := preload("res://scripts/simulation/resource_history.gd")

## Reason recorded for the hourly Data income.
const INCOME_REASON := "Hourly income"

## Emitted after reset() replaces the state with fresh starting values.
signal player_reset()

var _state: RefCounted
var _history: RefCounted
var _config: Resource
var _clock: Node


func _ready() -> void:
	_config = PLAYER_STATE.load_config()
	_clock = get_node_or_null(^"/root/SimClock")
	reset()
	if _clock:
		_clock.sim_tick.connect(_on_sim_tick)
	else:
		push_error("Player: SimClock not found; no hourly income")
	print("Player: created PlayerState %s" % str(_state.to_dict()))


## One simulated hour has passed: collect the hourly income.
func _on_sim_tick(_day: int, _hour: int, _total_hours: int) -> void:
	_state.change_value(&"data", _config.data_per_hour, INCOME_REASON)


## The player's single PlayerState. Always the same object until reset().
func get_state() -> RefCounted:
	return _state


## The log of resource changes for the current game (a ResourceHistory).
func get_history() -> RefCounted:
	return _history


## Replaces the state with a fresh one at its initial values (see
## config/player_config.tres) and starts a new, empty history.
func reset() -> void:
	_history = RESOURCE_HISTORY.new(_config.history_limit if _config else 0)
	_state = PLAYER_STATE.new()
	_state.on_change = _record
	player_reset.emit()


func _record(resource: StringName, old_value: float, new_value: float, reason: String) -> void:
	var total := 0
	var day := 1
	var hour := 0
	if _clock:
		total = _clock.get_total_hours()
		day = _clock.day
		hour = _clock.hour
	var e: Dictionary = _history.add(total, day, hour, resource, old_value, new_value, reason)
	if _config and _config.print_history:
		print("Player: " + RESOURCE_HISTORY.describe(e))
