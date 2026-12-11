extends Node
## Anti-synergies (Phase 11): combinations that create a problem, the
## opposite of synergies. Registered as the autoload "AntiSynergies". Pure
## simulation code, no interface. Every conflict comes from
## data/rules/anti_synergies.json (see its "about").
##
## A conflict is in force while all its requirements hold: upgrades owned and
## not disabled, and/or an ability's timed effect running. Its penalty
## modifiers are then registered with the Modifiers engine under the source
## "anti:<id>" (once: unregistered before registering, and only when the state
## changes; never strengthened by the upgrade boost), with its resource
## condition if it has one, so the modifier engine switches the penalty on and
## off as the resource crosses the threshold (e.g. Compute Exhaustion). The
## moment a requirement stops holding the penalty is unregistered.
##
## Other kinds:
##   cancels_effect  ends an ability's effect when an offensive ability is
##                   successfully used (only successful uses: a refused
##                   activation never triggers anything)
##   exclusive_group an upgrade exclusive_group whose members can never be
##                   owned together; already enforced by the upgrade rules,
##                   listed here so it is shown, and checked
##
## Anti-synergies only touch the mechanics they name. Every activation and
## clearing during play is reported in the Intel feed (terminal) and announced
## (conflict_changed); a new game resets them quietly.

## Phase 20: the fields a saved game stores (see SaveManager).
const SAVE_FIELDS := ["_armed", "_active"]

const PATH := "res://data/rules/anti_synergies.json"
const SOURCE_PREFIX := "anti:"
const OPERATIONS := ["add", "percent", "multiply", "bonus_scale"]
const MODIFIER_CONDITION := preload("res://scripts/simulation/modifier_condition.gd")

## Emitted when a conflict comes into force (true) or clears (false).
signal conflict_changed(conflict_id: String, active: bool)
## Emitted when a conflict cancels an ability's effect (215).
signal effect_cancelled(conflict_id: String, effect_id: String, by_ability: String)

var _defs := {}
var _order := PackedStringArray()
var _problems := PackedStringArray()
var _armed := {}    # ids whose requirements hold (penalty registered)
var _active := {}   # ids in force at the last update (requirements and condition)
var _upgrades: Node
var _abilities: Node
var _mods: Node


func _ready() -> void:
	_upgrades = get_node_or_null(^"/root/Upgrades")
	_abilities = get_node_or_null(^"/root/Abilities")
	_mods = get_node_or_null(^"/root/Modifiers")
	if _upgrades:
		_upgrades.level_gained.connect(func(_i, _l, _r): update())
		_upgrades.level_lost.connect(func(_i, _l, _r): update())
		_upgrades.disabled_changed.connect(func(_i, _d, _r): update())
		_upgrades.owned_reset.connect(func(): update(true))
	if _abilities:
		_abilities.effects_changed.connect(func(): update())
		_abilities.ability_used.connect(_on_ability_used)
	if _mods:
		_mods.condition_changed.connect(func(source, _s, _a): if String(source).begins_with(SOURCE_PREFIX): update())
	var player := get_node_or_null(^"/root/Player")
	if player:
		player.player_reset.connect(func(): update(true))
	load_file(PATH)
	print("AntiSynergies: loaded %d conflict(s) from %s%s" % [_order.size(), PATH, "" if _problems.is_empty() else " with %d problem(s)" % _problems.size()])
	for p in _problems:
		print("AntiSynergies:   ", p)


# --- Definitions ----------------------------------------------------------------

func load_file(path: String) -> int:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("anti_synergies")) != TYPE_ARRAY:
		load_entries([])
		_problems = PackedStringArray(["cannot read an \"anti_synergies\" list from %s" % path])
		return 0
	return load_entries(parsed.anti_synergies)


## Replaces every definition (the file's "anti_synergies" shape), dropping the
## old ones' penalties, and re-evaluates quietly.
func load_entries(entries: Array) -> int:
	for id in _armed.keys():
		if _mods:
			_mods.unregister_source(SOURCE_PREFIX + id)
	_armed.clear()
	_active.clear()
	_defs.clear()
	_order.clear()
	_problems.clear()
	for i in entries.size():
		var e = entries[i]
		if typeof(e) != TYPE_DICTIONARY:
			_problems.append("entry %d skipped: not an object" % (i + 1))
			continue
		var id := String(e.get("id", "")).strip_edges()
		if id.is_empty() or not id.is_valid_ascii_identifier() or _defs.has(id):
			_problems.append("entry %d skipped: missing, invalid or repeated id '%s'" % [i + 1, id])
			continue
		var p := _validate(id, e)
		if not p.is_empty():
			_problems.append_array(p)
			continue
		_defs[id] = {"id": id, "name": String(e.get("name", id)), "step": int(e.get("step", 0)), "result": String(e.get("result", "")),
			"requires": e.get("requires", []).duplicate(true), "condition": e.get("condition", {}).duplicate(true),
			"modifiers": e.get("modifiers", []).map(func(m): return {"target": String(m.target), "operation": String(m.operation), "value": float(m.value)}),
			"cancels_effect": e.get("cancels_effect", {}).duplicate(true), "exclusive_group": String(e.get("exclusive_group", ""))}
		_order.append(id)
	update(true)
	return _order.size()


func _validate(id: String, e: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for r in e.get("requires", []):
		if typeof(r) != TYPE_DICTIONARY:
			out.append("'%s': a requirement must be an object" % id)
		elif r.has("upgrade"):
			if _upgrades and not _upgrades.has_upgrade(String(r.upgrade)):
				out.append("'%s': upgrade '%s' doesn't exist" % [id, r.upgrade])
		elif r.has("ability_effect"):
			if _abilities and not _abilities.has_ability(String(r.ability_effect)):
				out.append("'%s': ability '%s' doesn't exist" % [id, r.ability_effect])
		else:
			out.append("'%s': unknown requirement %s" % [id, JSON.stringify(r)])
	for p in MODIFIER_CONDITION.validate(e.get("condition", {})):
		out.append("'%s': %s" % [id, p])
	for m in e.get("modifiers", []):
		if typeof(m) != TYPE_DICTIONARY or not OPERATIONS.has(String(m.get("operation", ""))) or typeof(m.get("value")) not in [TYPE_INT, TYPE_FLOAT]:
			out.append("'%s': invalid modifier %s" % [id, JSON.stringify(m)])
		elif _mods and _mods.registry and not _mods.registry.has_stat(String(m.get("target", ""))):
			out.append("'%s': '%s' isn't in the stat registry" % [id, m.get("target")])
	var c = e.get("cancels_effect", {})
	if not c.is_empty() and (_abilities and not _abilities.has_ability(String(c.get("effect", ""))) or String(c.get("on", "")) != "offensive_ability_used"):
		out.append("'%s': invalid cancels_effect %s" % [id, JSON.stringify(c)])
	var g := String(e.get("exclusive_group", ""))
	if g != "" and get_group_members(g).size() < 2:
		out.append("'%s': exclusive group '%s' has fewer than two upgrades" % [id, g])
	if e.get("modifiers", []).is_empty() and c.is_empty() and g == "":
		out.append("'%s': no effect" % id)
	return out


func get_ids() -> PackedStringArray:
	return _order.duplicate()


func get_count() -> int:
	return _order.size()


## A conflict's definition (a copy), or {}.
func get_definition(id: String) -> Dictionary:
	return _defs.get(id, {}).duplicate(true)


func get_load_problems() -> PackedStringArray:
	return _problems.duplicate()


## Upgrade ids in an exclusive group, in file order.
func get_group_members(group: String) -> PackedStringArray:
	var out := PackedStringArray()
	if _upgrades:
		for u in _upgrades.get_ids():
			if _upgrades.get_definition(u).exclusive_group == group:
				out.append(u)
	return out


## Conflicts that involve an upgrade (as a requirement or exclusive group member).
func get_conflicts_for_upgrade(upgrade_id: String) -> PackedStringArray:
	var out := PackedStringArray()
	for id in _order:
		var d: Dictionary = _defs[id]
		if d.requires.any(func(r): return String(r.get("upgrade", "")) == upgrade_id) or (d.exclusive_group != "" and get_group_members(d.exclusive_group).has(upgrade_id)):
			out.append(id)
	return out


## Conflicts that involve an ability (its effect is a requirement or is cancelled).
func get_conflicts_for_ability(ability_id: String) -> PackedStringArray:
	var out := PackedStringArray()
	for id in _order:
		var d: Dictionary = _defs[id]
		if d.requires.any(func(r): return String(r.get("ability_effect", "")) == ability_id) or String(d.cancels_effect.get("effect", "")) == ability_id:
			out.append(id)
	return out


## Conflicts whose condition watches a resource (e.g. "compute").
func get_conflicts_for_resource(resource: String) -> PackedStringArray:
	var out := PackedStringArray()
	for id in _order:
		if MODIFIER_CONDITION.watched(_defs[id].condition).has(resource):
			out.append(id)
	return out


# --- State ------------------------------------------------------------------------

## True if every requirement holds (the penalty is registered).
func requirements_met(id: String) -> bool:
	return _defs.has(id) and get_missing(id).is_empty()


## Requirements that don't hold: [{"text", "why"}].
func get_missing(id: String) -> Array:
	var out := []
	for r in _defs.get(id, {}).get("requires", []):
		if r.has("upgrade"):
			var u := String(r.upgrade)
			var n: String = _upgrades.get_definition(u).name if _upgrades and _upgrades.has_upgrade(u) else u
			if _upgrades == null or _upgrades.get_level(u) < 1:
				out.append({"text": n, "why": "not owned"})
			elif _upgrades.is_disabled(u):
				out.append({"text": n, "why": "disabled"})
		elif r.has("ability_effect"):
			var a := String(r.ability_effect)
			if _abilities == null or _abilities.get_effect_remaining(a, "") <= 0:
				var d = _abilities.get_definition(a) if _abilities else null
				out.append({"text": d.name if d else a, "why": "not running"})
	return out


## True if the conflict is in force now: requirements met and, if it has a
## condition, the condition holds. An exclusive group is always enforced.
func is_active(id: String) -> bool:
	var d: Dictionary = _defs.get(id, {})
	if d.is_empty():
		return false
	if d.exclusive_group != "":
		return true
	if not requirements_met(id):
		return false
	var player := get_node_or_null(^"/root/Player")
	return MODIFIER_CONDITION.is_met(d.condition, player.get_state() if player else null)


func get_active_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for id in _order:
		if is_active(id):
			out.append(id)
	return out


## Re-evaluates every conflict: registers the penalty of each whose
## requirements now hold, unregisters it from each whose don't, and reports
## every conflict that came into force or cleared. `quiet`: no reports.
func update(quiet := false) -> void:
	var changed := false
	for id in _order:
		var d: Dictionary = _defs[id]
		if d.modifiers.is_empty():
			continue
		var want := requirements_met(id)
		if want == _armed.has(id):
			continue
		changed = true
		var source: String = SOURCE_PREFIX + id
		if _mods:
			_mods.unregister_source(source)   # never registered twice
		if want:
			_armed[id] = true
			for m in d.modifiers:
				_register(source, m, d.condition)
		else:
			_armed.erase(id)
	var flips := []
	for id in _order:
		var on := is_active(id)
		if on != _active.has(id):
			flips.append([id, on])
			if on:
				_active[id] = true
			else:
				_active.erase(id)
	if changed and _mods:
		var reason := "Conflict"
		if not flips.is_empty():
			reason = ("Conflict: %s" if flips[0][1] else "Conflict cleared: %s") % _defs[flips[0][0]].name
		_mods.refresh(reason)
	for f in flips:
		conflict_changed.emit(f[0], f[1])
		if not quiet and _defs[f[0]].exclusive_group == "":
			_report(f[0], f[1])


func _register(source: String, m: Dictionary, condition: Dictionary) -> void:
	match m.operation:
		"add": _mods.register_flat(source, m.target, m.value, 1, condition, false)
		"percent": _mods.register_percent(source, m.target, m.value, 1, condition, false)
		"multiply": _mods.register_multiplier(source, m.target, m.value, 1, condition, false)
		"bonus_scale": _mods.register_bonus_scale(source, m.target, m.value, condition)


# 215: a successful offensive ability ends the effect a conflict names.
# (ability_used is only emitted for successful activations.)
func _on_ability_used(ability_id: String, _country: String, _sector: StringName, _change: float) -> void:
	var a = _abilities.get_definition(ability_id) if _abilities else null
	if a == null or not a.offensive:
		return
	for id in _order:
		var c: Dictionary = _defs[id].cancels_effect
		if c.is_empty() or c.get("on") != "offensive_ability_used":
			continue
		var eff := String(c.effect)
		if _abilities.get_effect_remaining(eff, "") <= 0:
			continue
		var en: String = _abilities.get_definition(eff).name
		_abilities.end_effect(eff, "", "%s cancelled by %s" % [en, a.name])
		effect_cancelled.emit(id, eff, ability_id)
		var intel := get_node_or_null(^"/root/Intel")
		if intel and intel.has_method("post"):
			intel.post("conflict", "Conflict: %s cancelled. %s is an offensive ability." % [en, a.name], {"conflict_id": id})


func _report(id: String, active: bool) -> void:
	var intel := get_node_or_null(^"/root/Intel")
	if intel == null or not intel.has_method("post"):
		return
	var d: Dictionary = _defs[id]
	if active:
		intel.post("conflict", "Conflict: %s. %s." % [d.name, d.result], {"conflict_id": id, "active": true})
	else:
		intel.post("conflict", "Conflict cleared: %s." % d.name, {"conflict_id": id, "active": false})


## Every requirement as text with its state: [["Quiet Mode", true], ["Hibernation running", false], ["while Compute < 10% of Max Compute", true]].
func describe_requirements(id: String) -> Array:
	var out := []
	var d: Dictionary = _defs.get(id, {})
	var missing := get_missing(id).map(func(m): return m.text)
	for r in d.get("requires", []):
		if r.has("upgrade"):
			var u := String(r.upgrade)
			var n: String = _upgrades.get_definition(u).name if _upgrades and _upgrades.has_upgrade(u) else u
			out.append([n, not missing.has(n)])
		elif r.has("ability_effect"):
			var a = _abilities.get_definition(String(r.ability_effect)) if _abilities else null
			var n: String = a.name if a else String(r.ability_effect)
			out.append([n + " running", not missing.has(n)])
	if not d.get("condition", {}).is_empty():
		var player := get_node_or_null(^"/root/Player")
		out.append([MODIFIER_CONDITION.describe(d.condition), MODIFIER_CONDITION.is_met(d.condition, player.get_state() if player else null)])
	if d.get("exclusive_group", "") != "":
		out.append(["only one of " + ", ".join(Array(get_group_members(d.exclusive_group)).map(func(u): return _upgrades.get_definition(u).name)), true])
	return out


## The conflict's penalty as text, e.g. "−20% Ability strength",
## "×0.75 Propagation rate bonus", "×1.5 AI malfunction chance (not active
## yet; pending: AI malfunction system)".
func describe_effects(id: String) -> String:
	var parts := PackedStringArray()
	for m in _defs.get(id, {}).get("modifiers", []):
		var label: String = _mods.get_label(m.target) if _mods else String(m.target)
		var v: float = m.value
		var s: String
		match m.operation:
			"percent": s = "%s%s%% %s" % ["−" if v < 0.0 else "+", _num(absf(v)), label]
			"multiply": s = "×%s %s" % [_num(v), label]
			"bonus_scale": s = "×%s %s bonus" % [_num(v), label]
			_: s = "%s%s %s" % ["−" if v < 0.0 else "+", _num(absf(v)), label]
		if _mods and not _mods.is_active(m.target):
			var pend: String = _mods.registry.get_pending_system(m.target) if _mods.registry else ""
			s += " (not active yet%s)" % ("; pending: " + pend if pend != "" else "")
		parts.append(s)
	return ", ".join(parts)


static func _num(v: float) -> String:
	v = snappedf(v, 0.01)
	return str(int(v)) if v == roundf(v) else str(v)
