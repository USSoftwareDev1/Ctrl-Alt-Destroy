class_name ResourceHistory
extends RefCounted
## A log of changes to the player's resources: when each one changed (in
## simulated time) and why.
##
## Pure simulation data, no interface. The Player global keeps one for the
## current game and adds an entry for every change to a resource.
##
## Each entry is a Dictionary:
##   total_hours  simulated hours since the start when it happened
##   day, hour    the simulation clock at that moment (e.g. Day 2, Hour 05)
##   resource     which resource changed (&"data", &"compute", ...)
##   old_value    value before the change
##   new_value    value after the change
##   change       new_value − old_value (negative for spending)
##   reason       why it changed, e.g. "Hourly income", "Debug panel"
##
## Entries are kept oldest first. With a limit set, the oldest entries are
## dropped once the log is full.

## Most entries kept (0 = no limit).
var limit: int = 0

var _entries: Array[Dictionary] = []
var _dropped := 0


func _init(max_entries: int = 0) -> void:
	limit = maxi(max_entries, 0)


## Records one change.
func add(total_hours: int, day: int, hour: int, resource: StringName, old_value: float, new_value: float, reason: String) -> Dictionary:
	var e := {
		"total_hours": total_hours,
		"day": day,
		"hour": hour,
		"resource": resource,
		"old_value": old_value,
		"new_value": new_value,
		"change": new_value - old_value,
		"reason": reason,
	}
	_entries.append(e)
	if limit > 0 and _entries.size() > limit:
		var extra := _entries.size() - limit
		_entries = _entries.slice(extra)
		_dropped += extra
	return e.duplicate()


## Number of entries currently kept.
func size() -> int:
	return _entries.size()


## Number of old entries dropped because of the limit.
func dropped_count() -> int:
	return _dropped


## All kept entries, oldest first (copies: editing them doesn't change the log).
func get_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in _entries:
		out.append(e.duplicate())
	return out


## Kept entries for one resource, oldest first.
func get_entries_for(resource: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in _entries:
		if e.resource == resource:
			out.append(e.duplicate())
	return out


## The newest `count` entries, oldest first.
func get_latest(count: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in _entries.slice(maxi(_entries.size() - count, 0)):
		out.append(e.duplicate())
	return out


## Empties the log.
func clear() -> void:
	_entries.clear()
	_dropped = 0


## One entry as a line of text, e.g.
## "Day 1, Hour 01  Data +1 (100 → 101)  Hourly income".
static func describe(e: Dictionary) -> String:
	var label: String = load("res://scripts/simulation/player_state.gd").LABELS.get(e.resource, String(e.resource))
	var pct: String = "%" if load("res://scripts/simulation/player_state.gd").is_percent(e.resource) else ""
	return "Day %d, Hour %02d  %s %s%s%s (%s%s → %s%s)  %s" % [
		e.day, e.hour, label, "+" if e.change >= 0.0 else "−", _num(absf(e.change)), pct,
		_num(e.old_value), pct, _num(e.new_value), pct, e.reason]


static func _num(v: float) -> String:
	return str(int(v)) if v == floorf(v) and absf(v) < 1.0e15 else "%.2f" % v
