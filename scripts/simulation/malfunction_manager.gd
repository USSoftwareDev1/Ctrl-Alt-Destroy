extends Node
## AI malfunction consequences (Phase 16, Step 330), the "Malfunctions"
## autoload. The Player decides whether a malfunction occurs (Step 329); this
## system only applies what it does, kept separate as the rules require.
##
## On each Player.malfunction_occurred it picks exactly one eligible effect
## (data/rules/malfunctions.json: weights, seeded by world seed and hour;
## ineligible effects are left out and the others share their chance) and
## places it as a timed, negative AI status effect (Abilities,
## data/abilities/ai_status_effects.json), so it expires on its own and
## Memory Purge can remove it early:
##   Resource Lock            15% of current Data, Compute and Energy is locked
##                            away (it can't be spent) and returned when the
##                            status ends, within the current limits
##   Processing Lag           ability cooldowns started while it lasts are +50%
##                            (the status's ability_cooldown modifier)
##   Cognitive Fragmentation  one owned, active upgrade (seeded pick) is
##                            disabled through the upgrade disable mechanism
##                            (reason "malfunction") and re-enabled when the
##                            status ends, if still owned and nothing else
##                            disables it
## Ownership, levels, prerequisites and permanent personality changes are
## never touched. However a status ends (expiry or removal), what it holds is
## resolved exactly once.

## Phase 20: the fields a saved game stores (see SaveManager).
const SAVE_FIELDS := ["_locked", "_fragmented"]

const DATA_PATH := "res://data/rules/malfunctions.json"
const REASON := "malfunction"
const LOCK_REASON := "Resource Lock (malfunction)"
const RELEASE_REASON := "Resource Lock released"

## Emitted when a malfunction effect is applied: its id and details.
signal effect_applied(effect_id: String, details: Dictionary)
## Emitted when a malfunction effect ends: its id and "expired" | "removed".
signal effect_ended(effect_id: String, how: String)

var _defs: Array = []          # [{"id", "status", "weight", ...}] in file order
var _by_id := {}
var _problems := PackedStringArray()
var _locked := {}              # resource -> amount locked by the active Resource Lock
var _fragmented := ""          # upgrade disabled by the active Cognitive Fragmentation
var _player: Node
var _abilities: Node
var _upgrades: Node


func _ready() -> void:
	_player = get_node_or_null(^"/root/Player")
	_abilities = get_node_or_null(^"/root/Abilities")
	_upgrades = get_node_or_null(^"/root/Upgrades")
	load_file(DATA_PATH)
	if _player:
		_player.malfunction_occurred.connect(_on_malfunction)
		_player.player_reset.connect(clear)
	if _abilities and _abilities.has_signal("ai_status_ended"):
		_abilities.ai_status_ended.connect(_on_status_ended)
	if _upgrades and _upgrades.has_signal("level_lost"):
		_upgrades.level_lost.connect(func(id, level, _r): if id == _fragmented and level < 1: _fragmented = "")


func load_file(path: String) -> bool:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("effects")) != TYPE_ARRAY:
		_problems = PackedStringArray(["cannot read %s" % path])
		return false
	load_entries(parsed.effects)
	return true


## Replaces the effect pool ({"id", "status", "weight", plus effect settings}).
func load_entries(entries: Array) -> void:
	_defs.clear()
	_by_id.clear()
	_problems = PackedStringArray()
	for e in entries:
		if typeof(e) != TYPE_DICTIONARY or String(e.get("id", "")) == "":
			_problems.append("a malfunction effect has no id")
			continue
		var d: Dictionary = e.duplicate(true)
		d.weight = maxf(0.0, float(d.get("weight", 1.0)))
		if _abilities and _abilities.get_ai_status_definition(String(d.get("status", ""))).is_empty():
			_problems.append("malfunction '%s': unknown AI status '%s'" % [d.id, d.get("status", "")])
			continue
		_defs.append(d)
		_by_id[d.id] = d


func get_problems() -> PackedStringArray:
	return _problems.duplicate()


func get_effect_ids() -> PackedStringArray:
	return PackedStringArray(_defs.map(func(d): return d.id))


func get_definition(effect_id: String) -> Dictionary:
	return _by_id.get(effect_id, {}).duplicate(true)


# ---- eligibility and selection ------------------------------------------------

## True if the effect's status is running now (it never runs twice at once).
func is_active(effect_id: String) -> bool:
	var d: Dictionary = _by_id.get(effect_id, {})
	if d.is_empty() or _abilities == null:
		return false
	return _abilities.get_ai_status_effects().any(func(e): return e.effect_id == d.status)


## Whether the effect could be applied now: not already running, and it has
## something to act on (resources to lock, an owned and active upgrade).
func is_eligible(effect_id: String) -> bool:
	var d: Dictionary = _by_id.get(effect_id, {})
	if d.is_empty() or d.weight <= 0.0 or is_active(effect_id):
		return false
	match effect_id:
		"resource_lock":
			var s = _player.get_state() if _player else null
			return s != null and Array(d.get("resources", [])).any(func(r): return s.get_value(StringName(r)) > 0.0)
		"cognitive_fragmentation":
			return not get_fragmentation_candidates().is_empty()
	return true


func get_eligible() -> PackedStringArray:
	return PackedStringArray(_defs.filter(func(d): return is_eligible(d.id)).map(func(d): return d.id))


## Owned, active (not disabled) upgrades, in upgrade file order.
func get_fragmentation_candidates() -> Array:
	if _upgrades == null:
		return []
	return Array(_upgrades.get_ids()).filter(func(id): return _upgrades.get_level(id) >= 1 and not _upgrades.is_disabled(id))


## The weighted pick among the eligible effects for roll r (0–1); "" if none.
func pick(r: float) -> String:
	var pool := Array(get_eligible())
	var total := 0.0
	for id in pool:
		total += _by_id[id].weight
	if total <= 0.0:
		return ""
	var x := r * total
	for id in pool:
		x -= _by_id[id].weight
		if x < 0.0:
			return id
	return pool.back()


func _rng(hours: int, salt: String) -> RandomNumberGenerator:
	var world := get_node_or_null(^"/root/WorldState")
	var rng := RandomNumberGenerator.new()
	rng.seed = ("malfunction-%s:%d:%d" % [salt, world.world_seed if world else 0, hours]).hash()
	return rng


# ---- applying -------------------------------------------------------------------

func _on_malfunction(rec: Dictionary) -> void:
	apply_for(rec)


## Applies one eligible effect for a malfunction record (Player.check_malfunction).
## Returns the details recorded in the malfunction history ({} if nothing
## could be applied).
func apply_for(rec: Dictionary) -> Dictionary:
	var hours := int(rec.get("hours", 0))
	var id := pick(_rng(hours, "effect").randf())
	var details := {}
	if id == "":
		details = {"effect": "", "name": "none", "text": "no malfunction effect could be applied"}
	else:
		details = apply_effect(id, hours)
	if _player and _player.has_method("add_malfunction_details"):
		_player.add_malfunction_details(hours, details)
	return details


## Applies one effect now (its status, plus what it holds). Returns
## {"effect", "name", "text", "hours" (duration), "expires" (time label), ...}.
func apply_effect(effect_id: String, hours: int = 0) -> Dictionary:
	var d: Dictionary = _by_id.get(effect_id, {})
	if d.is_empty() or not is_eligible(effect_id):
		return {}
	var sdef: Dictionary = _abilities.get_ai_status_definition(d.status)
	var dur: int = sdef.duration_ticks
	var clock := get_node_or_null(^"/root/SimClock")
	var details := {"effect": effect_id, "name": sdef.name, "hours": dur}
	if clock:
		details["expires"] = "Day %d, Hour %02d" % [(clock.get_total_hours() + dur) / clock.hours_per_day + 1, (clock.get_total_hours() + dur) % clock.hours_per_day]
	match effect_id:
		"resource_lock":
			var s = _player.get_state()
			var pct := clampf(float(d.get("lock_percent", 15.0)), 0.0, 100.0) / 100.0
			_locked = {}
			for r in d.get("resources", []):
				var amount: float = s.get_value(StringName(r)) * pct
				if amount > 0.0:
					var before: float = s.get_value(StringName(r))
					s.change_value(StringName(r), -amount, LOCK_REASON)
					_locked[String(r)] = before - s.get_value(StringName(r))
			details["locked"] = _locked.duplicate()
			details["text"] = "locked " + _amounts_text(_locked)
			_post("Malfunction: Resource Lock — %s locked for %d h." % [_amounts_text(_locked), dur])
		"processing_lag":
			details["text"] = "ability cooldowns started in the next %d h are +%s%%" % [dur, _num(_lag_percent(sdef))]
			_post("Malfunction: Processing Lag — ability cooldowns +%s%% for %d h." % [_num(_lag_percent(sdef)), dur])
		"cognitive_fragmentation":
			var cands := get_fragmentation_candidates()
			_fragmented = String(cands[_rng(hours, "upgrade").randi_range(0, cands.size() - 1)])
			_upgrades.set_disabled(_fragmented, true, REASON)
			details["upgrade"] = _fragmented
			details["text"] = "%s offline" % _upgrades.get_definition(_fragmented).name
			_post("Malfunction: Cognitive Fragmentation — %s is offline for %d h." % [_upgrades.get_definition(_fragmented).name, dur])
	# Placed during the sim tick, before the Abilities and Modifiers count this
	# hour down: one extra hour so it lasts exactly `dur` simulated hours.
	var in_tick: bool = clock != null and clock.has_method("is_ticking") and clock.is_ticking()
	_abilities.apply_ai_status_effect(d.status, dur + (1 if in_tick else 0), "malfunction")
	details["text"] = String(details.get("text", ""))
	effect_applied.emit(effect_id, details.duplicate(true))
	return details


## A status ended (expired or removed, e.g. by Memory Purge): resolve what it
## held, exactly once.
func _on_status_ended(status_id: String, how: String) -> void:
	for d in _defs:
		if d.status != status_id:
			continue
		match String(d.id):
			"resource_lock":
				_release_locked()
			"cognitive_fragmentation":
				_restore_fragmented()
		effect_ended.emit(String(d.id), how)


func _release_locked() -> void:
	if _locked.is_empty():
		return
	var s = _player.get_state() if _player else null
	var back := {}
	var held := _locked.duplicate()
	_locked = {}   # cleared first: never returned twice
	if s:
		for r in held:
			var before: float = s.get_value(StringName(r))
			s.change_value(StringName(r), float(held[r]), RELEASE_REASON)
			back[r] = s.get_value(StringName(r)) - before
	_post("Resource Lock released: %s returned." % _amounts_text(back))


func _restore_fragmented() -> void:
	if _fragmented == "":
		return
	var id := _fragmented
	_fragmented = ""
	if _upgrades and _upgrades.get_level(id) >= 1:
		_upgrades.set_disabled(id, false, REASON)
		_post("Cognitive Fragmentation over: %s is back online%s." % [_upgrades.get_definition(id).name, "" if not _upgrades.is_disabled(id) else " (still disabled for another reason)"])


## Forgets everything (a new game; the old state is gone, nothing is returned).
func clear() -> void:
	_locked = {}
	_fragmented = ""


# ---- queries and display ---------------------------------------------------------

func get_locked() -> Dictionary:
	return _locked.duplicate()


func get_fragmented_upgrade() -> String:
	return _fragmented


## Hours left on an effect's status (0 if not active).
func get_hours_left(effect_id: String) -> int:
	var d: Dictionary = _by_id.get(effect_id, {})
	if d.is_empty() or _abilities == null:
		return 0
	for e in _abilities.get_ai_status_effects():
		if e.effect_id == d.status:
			return int(e.remaining)
	return 0


## One line per active malfunction effect, e.g. "Resource Lock: 15 Data,
## 15 Compute, 15 Energy locked, 20 h left".
func describe_active() -> PackedStringArray:
	var out := PackedStringArray()
	for d in _defs:
		var left := get_hours_left(d.id)
		if left <= 0:
			continue
		var name: String = _abilities.get_ai_status_definition(d.status).name
		match String(d.id):
			"resource_lock":
				out.append("%s: %s locked, %d h left" % [name, _amounts_text(_locked), left])
			"processing_lag":
				out.append("%s: ability cooldowns +%s%%, %d h left" % [name, _num(_lag_percent(_abilities.get_ai_status_definition(d.status))), left])
			"cognitive_fragmentation":
				out.append("%s: %s offline, %d h left" % [name, _upgrades.get_definition(_fragmented).name if _fragmented != "" else "an upgrade", left])
	return out


## Hours an upgrade stays offline because of Cognitive Fragmentation (0 if not).
func get_upgrade_offline_hours(upgrade_id: String) -> int:
	return get_hours_left("cognitive_fragmentation") if upgrade_id == _fragmented else 0


## Save state (pending): {"locked", "fragmented"}; the statuses' timers are
## saved with the AI status effects.
func get_state() -> Dictionary:
	return {"locked": _locked.duplicate(), "fragmented": _fragmented}


func restore_state(d: Dictionary) -> void:
	_locked = (d.get("locked", {}) as Dictionary).duplicate()
	_fragmented = String(d.get("fragmented", ""))


static func _lag_percent(sdef: Dictionary) -> float:
	for m in sdef.get("modifiers", []):
		if m.target == "ability_cooldown" and m.operation == "percent":
			return float(m.value)
	return 0.0


static func _amounts_text(amounts: Dictionary) -> String:
	var parts := PackedStringArray()
	for r in amounts:
		parts.append("%s %s" % [_num(snappedf(float(amounts[r]), 0.1)), String(r).capitalize()])
	return ", ".join(parts) if not parts.is_empty() else "nothing"


static func _num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else str(snappedf(v, 0.1))


func _post(text: String) -> void:
	var intel := get_node_or_null(^"/root/Intel")
	if intel and intel.has_method("post"):
		intel.post("malfunction", text)
