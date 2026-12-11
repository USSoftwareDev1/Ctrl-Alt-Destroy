extends Node
## The stolen AI's dialogue (Phase 16, Step 331), the "AIDialogue" autoload.
## Predefined lines only (data/ai/ai_dialogue.json): no generated text and
## no external services. Display and bookkeeping only: dialogue never
## changes a gameplay statistic.
##
## Each line has:
##   id          unique name
##   trigger     what makes it speak (an existing game signal):
##                 {"type": "game_start"}                starting country chosen
##                 {"type": "malfunction", "effect": id?} a malfunction effect applied
##                 {"type": "upgrade_completed", "upgrade": id?, "min_tier": n?}
##                 {"type": "decision", "event": name?}  a choice event resolved
##                 {"type": "milestone", "milestone": id}  (Step 332) a major milestone
##                   (Milestones autoload: first_full_influence, global_influence_25/50/75,
##                   first_collapse, first_permanent_collapse, global_collapse_25/50/75,
##                   alert_stage_1…5, endgame_countdown, first_tier4_upgrade,
##                   all_autonomy_upgrades), reached once per campaign
##                 {"type": "threshold", "stat": s, "above": n} / {"below": n}
##                   fires once each time the statistic CROSSES the threshold
##                   (not while it stays past it). stat: autonomy, volatility,
##                   loyalty, ai_integrity (optional "of": "max_ai_integrity"
##                   = a percentage of the current maximum)
##   conditions  optional, all must hold: ModifierCondition entries on the
##               player's state, e.g. {"resource": "autonomy", "at_least": 40},
##               {"resource": "ai_integrity", "below": 30, "of": "max_ai_integrity"}
##   variants    one or more texts; one is picked (seeded)
##   weight      relative chance among lines eligible for the same trigger (1)
##   cooldown_hours  hours before this line can speak again (default setting)
##   once        true = at most once per campaign
##   priority    "ordinary" (default) or "important": important lines ignore
##               the global cooldown and also open an AI transmission popup
## Settings: global_cooldown_hours (no ordinary line within this many hours
## of the last line), default_cooldown_hours.
##
## When a trigger fires, the eligible lines (matching trigger, conditions met,
## not cooling down, not used up) are found first; one is picked by seeded
## weighted random (world seed, hour, trigger), then one of its variants.

## Phase 20: the fields a saved game stores (see SaveManager).
const SAVE_FIELDS := ["_history", "_last_spoken", "_used", "_last_any", "_queue"]

const PATH := "res://data/ai/ai_dialogue.json"
const MALFUNCTION_TRIGGER := "malfunction"

## Emitted when the AI speaks: the history entry.
signal dialogue_spoken(entry: Dictionary)

var global_cooldown_hours := 6
var default_cooldown_hours := 24
var _lines: Array = []
var _by_id := {}
var _problems := PackedStringArray()
var _history: Array = []         # {"hours", "time", "id", "text", "trigger", "priority"}
var _last_spoken := {}           # line id -> hour it last spoke
var _used := {}                  # line id -> true (once-per-campaign lines spoken)
var _last_any := -1000000        # hour of the last line (global cooldown)
## (Step 332) Triggers whose lines wait for the global cooldown instead of
## being dropped (simultaneous milestones are never lost).
const QUEUED_TRIGGERS := ["milestone"]
var _queue: Array = []           # waiting trigger contexts, oldest first
var _player: Node
var _clock: Node


func _ready() -> void:
	_player = get_node_or_null(^"/root/Player")
	_clock = get_node_or_null(^"/root/SimClock")
	load_file(PATH)
	if _clock:
		_clock.sim_tick.connect(func(_d, _h, _t): deliver_queued())
	if _player:
		_player.resource_changed.connect(_on_resource_changed)
		_player.starting_country_chosen.connect(func(_c): fire({"type": "game_start"}))
		_player.player_reset.connect(clear)
	var mal := get_node_or_null(^"/root/Malfunctions")
	if mal:
		mal.effect_applied.connect(func(eid, _d): fire({"type": MALFUNCTION_TRIGGER, "effect": eid}))
	var up := get_node_or_null(^"/root/Upgrades")
	if up:
		up.level_gained.connect(func(id, _lvl, _r): fire({"type": "upgrade_completed", "upgrade": id, "tier": up.get_definition(id).tier if up.get_definition(id) else 0}))
	var ms := get_node_or_null(^"/root/Milestones")
	if ms:
		ms.milestone_reached.connect(func(mid): fire({"type": "milestone", "milestone": mid}))
	var ev := get_node_or_null(^"/root/EventManager")
	if ev:
		ev.choice_resolved.connect(func(c, opt): fire({"type": "decision", "event": c.get("event", ""), "option": opt}))


func load_file(path: String) -> bool:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("lines")) != TYPE_ARRAY:
		_problems = PackedStringArray(["cannot read %s" % path])
		return false
	global_cooldown_hours = maxi(0, int(parsed.get("global_cooldown_hours", 6)))
	default_cooldown_hours = maxi(0, int(parsed.get("default_cooldown_hours", 24)))
	load_entries(parsed.lines)
	return true


const TRIGGERS := ["game_start", "malfunction", "upgrade_completed", "decision", "threshold", "milestone"]
const STATS := ["autonomy", "volatility", "loyalty", "ai_integrity"]


## Replaces the lines (same format as the file); bad entries are reported and skipped.
func load_entries(entries: Array) -> void:
	_lines.clear()
	_by_id.clear()
	_problems = PackedStringArray()
	var MC = load("res://scripts/simulation/modifier_condition.gd")
	for e in entries:
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var id := String(e.get("id", ""))
		var probs := PackedStringArray()
		if id == "" or _by_id.has(id):
			probs.append("a dialogue line has a missing or duplicate id '%s'" % id)
		var t = e.get("trigger", {})
		if typeof(t) != TYPE_DICTIONARY or not String(t.get("type", "")) in TRIGGERS:
			probs.append("line '%s': trigger type must be one of %s" % [id, ", ".join(TRIGGERS)])
		elif t.type == "milestone" and not String(t.get("milestone", "")) in load("res://scripts/simulation/milestones.gd").IDS:
			probs.append("line '%s': unknown milestone '%s'" % [id, t.get("milestone", "")])
		elif t.type == "threshold" and (not String(t.get("stat", "")) in STATS or (t.has("above") == t.has("below"))):
			probs.append("line '%s': a threshold needs a stat (%s) and exactly one of above / below" % [id, ", ".join(STATS)])
		var variants = e.get("variants", [])
		if typeof(variants) != TYPE_ARRAY or variants.is_empty():
			probs.append("line '%s': needs at least one variant text" % id)
		for c in e.get("conditions", []):
			for cp in MC.validate(c):
				probs.append("line '%s': condition %s" % [id, cp])
		if not String(e.get("priority", "ordinary")) in ["ordinary", "important"]:
			probs.append("line '%s': priority must be ordinary or important" % id)
		if not probs.is_empty():
			_problems.append_array(probs)
			continue
		var d: Dictionary = e.duplicate(true)
		d.weight = maxf(0.0, float(d.get("weight", 1.0)))
		d.cooldown_hours = maxi(0, int(d.get("cooldown_hours", default_cooldown_hours)))
		d.once = bool(d.get("once", false))
		d.priority = String(d.get("priority", "ordinary"))
		d.conditions = d.get("conditions", [])
		_lines.append(d)
		_by_id[id] = d


func get_problems() -> PackedStringArray:
	return _problems.duplicate()


func get_line_ids() -> PackedStringArray:
	return PackedStringArray(_lines.map(func(d): return d.id))


# ---- triggers -----------------------------------------------------------------

func _hours() -> int:
	return _clock.get_total_hours() if _clock else 0


## Threshold crossings: a player value changed from old to new.
func _on_resource_changed(resource: StringName, old_value: float, new_value: float, _reason: String) -> void:
	var stat := String(resource)
	if not stat in STATS:
		return
	for d in _lines:
		var t: Dictionary = d.trigger
		if t.type != "threshold" or String(t.stat) != stat:
			continue
		var o := _as_measured(t, old_value)
		var n := _as_measured(t, new_value)
		var crossed: bool = (t.has("above") and o < float(t.above) and n >= float(t.above)) or (t.has("below") and o >= float(t.below) and n < float(t.below))
		if crossed:
			fire({"type": "threshold", "stat": stat, "line": d.id})


# A value as the threshold measures it (a % of the maximum with "of").
func _as_measured(t: Dictionary, v: float) -> float:
	if not t.has("of") or _player == null or _player.get_state() == null:
		return v
	var mx: float = _player.get_state().get_value(StringName(String(t.of)))
	return 0.0 if mx <= 0.0 else 100.0 * v / mx


## Whether a line answers this trigger (its type and any filters).
func matches(d: Dictionary, ctx: Dictionary) -> bool:
	var t: Dictionary = d.trigger
	if t.type != ctx.get("type", ""):
		return false
	match String(t.type):
		"threshold":
			return ctx.get("line", "") == d.id   # each threshold line is its own crossing
		"malfunction":
			return not t.has("effect") or t.effect == ctx.get("effect", "")
		"upgrade_completed":
			return (not t.has("upgrade") or t.upgrade == ctx.get("upgrade", "")) and int(ctx.get("tier", 0)) >= int(t.get("min_tier", 0))
		"decision":
			return not t.has("event") or t.event == ctx.get("event", "")
		"milestone":
			return t.get("milestone", "") == ctx.get("milestone", "")
	return true


## Lines that could speak for this trigger now: matching, conditions met,
## not on their own cooldown, not used up (once), and outside the global
## cooldown unless important.
func get_eligible(ctx: Dictionary, ignore_global := false) -> Array:
	var now := _hours()
	var s = _player.get_state() if _player else null
	var MC = load("res://scripts/simulation/modifier_condition.gd")
	var out := []
	for d in _lines:
		if d.weight <= 0.0 or not matches(d, ctx):
			continue
		if d.once and _used.has(d.id):
			continue
		if _last_spoken.has(d.id) and now - int(_last_spoken[d.id]) < d.cooldown_hours:
			continue
		if not ignore_global and d.priority != "important" and now - _last_any < global_cooldown_hours:
			continue
		if not d.conditions.all(func(c): return MC.is_met(c, s)):
			continue
		out.append(d)
	return out


func _rng(salt: String) -> RandomNumberGenerator:
	var world := get_node_or_null(^"/root/WorldState")
	var rng := RandomNumberGenerator.new()
	rng.seed = ("ai-dialogue:%s:%d:%d" % [salt, world.world_seed if world else 0, _hours()]).hash()
	return rng


## A trigger happened: the AI may speak one line. Returns the history entry ({} if silent).
func fire(ctx: Dictionary) -> Dictionary:
	var pool := get_eligible(ctx)
	if pool.is_empty():
		# Step 332: a milestone line held back only by the global cooldown
		# waits in the queue instead of being lost
		if String(ctx.get("type", "")) in QUEUED_TRIGGERS and not get_eligible(ctx, true).is_empty():
			_queue.append(ctx.duplicate())
		return {}
	var key := "%s:%s" % [ctx.get("type", ""), ctx.get("line", ctx.get("milestone", ctx.get("upgrade", ctx.get("effect", ctx.get("event", "")))))]
	var rng := _rng(key)
	var total := 0.0
	for d in pool:
		total += d.weight
	var x := rng.randf() * total
	var line: Dictionary = pool.back()
	for d in pool:
		x -= d.weight
		if x < 0.0:
			line = d
			break
	var variants: Array = line.variants
	var text := String(variants[rng.randi_range(0, variants.size() - 1)])
	return speak(line, text, ctx)


func speak(line: Dictionary, text: String, ctx: Dictionary = {}) -> Dictionary:
	var now := _hours()
	_last_spoken[line.id] = now
	_last_any = now
	if line.once:
		_used[line.id] = true
	var entry := {"hours": now, "time": _clock.get_time_label() if _clock else "", "id": line.id, "text": text,
		"trigger": String(ctx.get("type", "")), "priority": line.priority}
	_history.append(entry)
	var intel := get_node_or_null(^"/root/Intel")
	if intel and intel.has_method("post"):
		intel.post("ai_dialogue", text)
	if line.priority == "important":
		var ev := get_node_or_null(^"/root/EventManager")
		if ev and ev.has_method("queue_ai_transmission"):
			ev.queue_ai_transmission(text)
	dialogue_spoken.emit(entry.duplicate())
	return entry


## Speaks the oldest waiting milestone line once the global cooldown allows
## (one per hour, so they don't arrive all at once). Returns the entry or {}.
func deliver_queued() -> Dictionary:
	while not _queue.is_empty():
		if _hours() - _last_any < global_cooldown_hours:
			return {}
		var ctx: Dictionary = _queue.pop_front()
		var e := fire(ctx)
		if not e.is_empty():
			return e
	return {}


func get_queue() -> Array:
	return _queue.duplicate(true)


# ---- history and state -------------------------------------------------------------

func get_history() -> Array:
	return _history.duplicate(true)


## Save state (pending): history, per-line last hours, once-used lines, last line hour.
func get_state() -> Dictionary:
	return {"history": _history.duplicate(true), "last_spoken": _last_spoken.duplicate(), "used": _used.keys(), "last_any": _last_any, "queue": _queue.duplicate(true)}


func restore_state(d: Dictionary) -> void:
	_history = (d.get("history", []) as Array).duplicate(true)
	_last_spoken = (d.get("last_spoken", {}) as Dictionary).duplicate()
	_used = {}
	for id in d.get("used", []):
		_used[String(id)] = true
	_last_any = int(d.get("last_any", -1000000))
	_queue = (d.get("queue", []) as Array).duplicate(true)


func clear() -> void:
	_queue.clear()
	_history.clear()
	_last_spoken.clear()
	_used.clear()
	_last_any = -1000000
