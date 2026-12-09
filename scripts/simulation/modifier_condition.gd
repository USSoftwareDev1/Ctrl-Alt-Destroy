class_name ModifierCondition
extends RefCounted
## Conditions for conditional modifiers (Phase 11): a modifier that counts only
## while one of the player's resources is past a threshold.
##
## A condition is a Dictionary, written in data next to a modifier:
##   {"resource": "exposure", "at_least": 50}   active while Exposure ≥ 50
##   {"resource": "ai_integrity", "below": 25}  active while AI Integrity < 25
##   {"resource": "data", "at_least": 100, "below": 500}  active in between
## resource: a player resource or limit (PlayerState: data, compute, energy,
## ai_integrity, exposure, max_compute, max_ai_integrity). at_least and below
## are the thresholds; at least one is needed. An empty Dictionary means no
## condition (always active).
## Optional "of": another resource or limit; the thresholds are then percents
## of its current value, e.g. {"resource": "compute", "below": 10,
## "of": "max_compute"} = while Compute is below 10% of max Compute (so the
## threshold moves when max Compute changes).
##
## Pure rules, no state: the Modifiers engine checks conditions whenever a
## resource changes and switches the modifier on or off as it crosses.

const PLAYER_STATE := preload("res://scripts/simulation/player_state.gd")


## Problems with a condition, as readable messages (empty if it is valid, or
## if it is empty: no condition).
static func validate(c: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if c.is_empty():
		return out
	var r := String(c.get("resource", ""))
	if not PLAYER_STATE.is_stat(StringName(r)):
		out.append("condition names unknown resource '%s'" % r)
	var has_low := c.has("at_least")
	var has_high := c.has("below")
	if not has_low and not has_high:
		out.append("condition on '%s' needs \"at_least\" and/or \"below\"" % r)
	for k in ["at_least", "below"]:
		if c.has(k) and typeof(c[k]) not in [TYPE_INT, TYPE_FLOAT]:
			out.append("condition \"%s\" must be a number" % k)
	if has_low and has_high and typeof(c.at_least) in [TYPE_INT, TYPE_FLOAT] and typeof(c.below) in [TYPE_INT, TYPE_FLOAT] and float(c.at_least) >= float(c.below):
		out.append("condition can never be met: at_least %s is not below %s" % [c.at_least, c.below])
	if c.has("of") and not PLAYER_STATE.is_stat(StringName(String(c.of))):
		out.append("condition \"of\" names unknown resource '%s'" % c.of)
	for k in c:
		if not String(k) in ["resource", "at_least", "below", "of"]:
			out.append("condition has unknown key '%s'" % k)
	return out


## True if the condition holds for `state` (a PlayerState). An empty condition
## always holds; an invalid one, or no state, never does.
static func is_met(c: Dictionary, state) -> bool:
	if c.is_empty():
		return true
	if state == null or not validate(c).is_empty():
		return false
	var v: float = state.get_value(StringName(String(c.resource)))
	var scale := 1.0
	if c.has("of"):
		scale = state.get_value(StringName(String(c.of))) / 100.0   # thresholds are percents of it
	if c.has("at_least") and v < float(c.at_least) * scale:
		return false
	if c.has("below") and v >= float(c.below) * scale:
		return false
	return true


## The resource a condition watches ("" for none).
static func resource_of(c: Dictionary) -> String:
	return String(c.get("resource", ""))


## Every resource or limit whose change can flip the condition (its resource,
## and its "of" if any).
static func watched(c: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if c.has("resource"):
		out.append(String(c.resource))
	if c.has("of"):
		out.append(String(c.of))
	return out


## Player-facing text, e.g. "while Exposure ≥ 50%", "while AI Integrity < 25%",
## "while Data 100–500" ("" for no condition).
static func describe(c: Dictionary) -> String:
	if c.is_empty():
		return ""
	var r := StringName(String(c.get("resource", "")))
	var label: String = PLAYER_STATE.LABELS.get(r, String(r).capitalize())
	var unit := "%" if PLAYER_STATE.is_percent(r) else ""
	if c.has("of"):
		var of_label: String = PLAYER_STATE.LABELS.get(StringName(String(c.of)), String(c.of).capitalize())
		unit = "%% of %s" % of_label
	if c.has("at_least") and c.has("below"):
		return "while %s %s–%s%s" % [label, _num(c.at_least), _num(c.below), unit]
	if c.has("at_least"):
		return "while %s ≥ %s%s" % [label, _num(c.at_least), unit]
	return "while %s < %s%s" % [label, _num(c.get("below", 0)), unit]


static func _num(v) -> String:
	var f := float(v)
	return str(int(f)) if f == floorf(f) else str(f)
