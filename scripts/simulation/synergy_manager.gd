extends Node
## Synergies (Phase 11): special bonuses that need two or more upgrades owned
## together.
##
## Registered as the autoload "Synergies". Pure simulation code, no interface.
## Every synergy comes from data/rules/synergies.json: id, name, description,
## the upgrades it requires (two or more) and its modifiers.
##
## Rules:
##   1. A synergy is active only while every required upgrade is owned and
##      active (not disabled).
##   2. When any of them is devolved, disabled or lost to a new game, the
##      synergy deactivates at once.
##   3. It reactivates by itself as soon as all requirements are met again.
##   4. It is binary: active or inactive, never stronger with upgrade levels.
##   5. Its effects are applied through the Modifiers engine: registered under
##      the source "synergy:<id>" when it activates (flat, percentage or
##      multiplier, counted once, at full strength, not strengthened by the
##      upgrade boost) and unregistered when it deactivates. Each synergy is
##      registered at most once (it is unregistered before registering, and
##      only switches when its state changes).
##   6. Effects on statistics no system reads yet are registered all the same
##      and shown as "not active yet" (stat registry read_by), like upgrade
##      effects.
## Each activation and deactivation during play is reported in the Intel feed
## (terminal) and announced (synergy_changed); a new game deactivates
## everything quietly.

## Phase 20: the fields a saved game stores (see SaveManager).
const SAVE_FIELDS := ["_active"]

const PATH := "res://data/rules/synergies.json"
## Prefix of the Modifiers source a synergy registers under.
const SOURCE_PREFIX := "synergy:"
const OPERATIONS := ["add", "percent", "multiply"]
const ACTIVATED_REASON := "Synergy activated: %s"
const DEACTIVATED_REASON := "Synergy deactivated: %s"

## Emitted when a synergy activates (true) or deactivates (false).
signal synergy_changed(synergy_id: String, active: bool)
## Emitted after definitions are (re)loaded.
signal synergies_loaded(count: int)

var source_path := ""
var _defs := {}                      # id -> {"id", "name", "description", "requires", "modifiers"}
var _order := PackedStringArray()    # ids in file order
var _problems := PackedStringArray()
var _active := {}                    # ids of active synergies
var _raw := []                       # the entries last loaded (re-checked when upgrades reload)
var _upgrades: Node


func _ready() -> void:
	_upgrades = get_node_or_null(^"/root/Upgrades")
	if _upgrades:
		_upgrades.level_gained.connect(func(_id, _l, _r): update())
		_upgrades.level_lost.connect(func(_id, _l, _r): update())
		_upgrades.disabled_changed.connect(func(_id, _d, _r): update())
		_upgrades.owned_reset.connect(func(): update(true))
		# Upgrade data reloaded: check the same synergy definitions against it again.
		_upgrades.upgrades_loaded.connect(func(_n): load_entries(_raw.duplicate(true)))
	load_file(PATH)
	print("Synergies: loaded %d synerg%s from %s%s" % [_order.size(), "y" if _order.size() == 1 else "ies", source_path,
		"" if _problems.is_empty() else " with %d problem(s)" % _problems.size()])
	for p in _problems:
		print("Synergies:   ", p)


# --- Definitions ----------------------------------------------------------------

## Replaces every definition with the ones in `path` and re-evaluates.
func load_file(path: String) -> int:
	source_path = path
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("synergies")) != TYPE_ARRAY:
		_clear_all(true)
		_defs.clear(); _order.clear()
		_problems = PackedStringArray(["cannot read a \"synergies\" list from %s" % path])
		synergies_loaded.emit(0)
		return 0
	return load_entries(parsed.synergies)


## Replaces every definition with these (the file's "synergies" shape), drops
## the registrations of the old ones and re-evaluates.
func load_entries(entries: Array) -> int:
	_raw = entries.duplicate(true)
	_clear_all(true)
	_defs.clear()
	_order.clear()
	_problems.clear()
	var mods := get_node_or_null(^"/root/Modifiers")
	for i in entries.size():
		var e = entries[i]
		if typeof(e) != TYPE_DICTIONARY:
			_problems.append("entry %d skipped: not an object" % (i + 1))
			continue
		var id := String(e.get("id", "")).strip_edges()
		if id.is_empty() or not id.is_valid_ascii_identifier():
			_problems.append("entry %d skipped: missing or invalid id '%s'" % [i + 1, id])
			continue
		if _defs.has(id):
			_problems.append("entry %d skipped: id '%s' is already used" % [i + 1, id])
			continue
		var req := []
		for r in e.get("requires", []):
			if not req.has(String(r)):
				req.append(String(r))
		var bad := false
		if req.size() < 2:
			_problems.append("'%s' skipped: needs two or more required upgrades" % id)
			bad = true
		for r in req:
			if _upgrades and not _upgrades.has_upgrade(r):
				_problems.append("'%s' skipped: required upgrade '%s' doesn't exist" % [id, r])
				bad = true
		var ms := []
		for m in e.get("modifiers", []):
			if typeof(m) != TYPE_DICTIONARY:
				continue
			var t := String(m.get("target", ""))
			var op := String(m.get("operation", ""))
			var v = m.get("value")
			if not OPERATIONS.has(op) or typeof(v) not in [TYPE_INT, TYPE_FLOAT] or (op == "multiply" and float(v) < 0.0):
				_problems.append("'%s' skipped: invalid modifier %s" % [id, JSON.stringify(m)])
				bad = true
			elif mods and mods.registry and not mods.registry.has_stat(t):
				_problems.append("'%s' skipped: '%s' isn't in the stat registry" % [id, t])
				bad = true
			else:
				ms.append({"target": t, "operation": op, "value": float(v)})
		if ms.is_empty() and not bad:
			_problems.append("'%s' skipped: no modifiers" % id)
			bad = true
		if bad:
			continue
		_defs[id] = {"id": id, "name": String(e.get("name", id)), "description": String(e.get("description", "")), "requires": req, "modifiers": ms}
		_order.append(id)
	synergies_loaded.emit(_order.size())
	update(true)
	return _order.size()


func get_ids() -> PackedStringArray:
	return _order.duplicate()


func get_count() -> int:
	return _order.size()


func has_synergy(id: String) -> bool:
	return _defs.has(id)


## A synergy's definition (a copy), or {}.
func get_definition(id: String) -> Dictionary:
	return _defs.get(id, {}).duplicate(true)


func get_load_problems() -> PackedStringArray:
	return _problems.duplicate()


## Synergies that require this upgrade, in file order.
func get_synergies_for(upgrade_id: String) -> PackedStringArray:
	var out := PackedStringArray()
	for id in _order:
		if _defs[id].requires.has(upgrade_id):
			out.append(id)
	return out


# --- State ------------------------------------------------------------------------

func is_active(id: String) -> bool:
	return _active.has(id)


## Ids of every active synergy, in file order.
func get_active_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for id in _order:
		if _active.has(id):
			out.append(id)
	return out


## What still stands in the way: [{"upgrade", "name", "why" ("not owned" or
## "disabled")}], empty when every requirement is met.
func get_missing(id: String) -> Array:
	var out := []
	if not _defs.has(id) or _upgrades == null:
		return out
	for r in _defs[id].requires:
		var n: String = _upgrades.get_definition(r).name if _upgrades.has_upgrade(r) else r
		if _upgrades.get_level(r) < 1:
			out.append({"upgrade": r, "name": n, "why": "not owned"})
		elif _upgrades.is_disabled(r):
			out.append({"upgrade": r, "name": n, "why": "disabled"})
	return out


## True if every required upgrade is owned and active.
func requirements_met(id: String) -> bool:
	return _defs.has(id) and get_missing(id).is_empty()


## Re-evaluates every synergy and switches the ones whose requirements changed
## (called whenever an upgrade is bought, devolved, disabled or enabled, and on
## a new game). `quiet`: no Intel reports (a new game, reloading data).
func update(quiet := false) -> void:
	var changed := []
	for id in _order:
		var want := requirements_met(id)
		if want != _active.has(id):
			changed.append([id, want])
	if changed.is_empty():
		return
	var mods := get_node_or_null(^"/root/Modifiers")
	for c in changed:
		var id: String = c[0]
		if c[1]:
			_active[id] = true
			_register(id, mods)
		else:
			_active.erase(id)
			if mods:
				mods.unregister_source(SOURCE_PREFIX + id)
	if mods:
		var first: Array = changed[0]
		mods.refresh((ACTIVATED_REASON if first[1] else DEACTIVATED_REASON) % _defs[first[0]].name)
	for c in changed:
		synergy_changed.emit(c[0], c[1])
		if not quiet:
			_report(c[0], c[1])


func _register(id: String, mods: Node) -> void:
	if mods == null:
		return
	var source: String = SOURCE_PREFIX + id
	mods.unregister_source(source)   # never registered twice
	for m in _defs[id].modifiers:
		match m.operation:
			"add": mods.register_flat(source, m.target, m.value, 1, {}, false)
			"percent": mods.register_percent(source, m.target, m.value, 1, {}, false)
			"multiply": mods.register_multiplier(source, m.target, m.value, 1, {}, false)


func _clear_all(quiet: bool) -> void:
	var mods := get_node_or_null(^"/root/Modifiers")
	var ids: Array = _active.keys()
	for id in ids:
		_active.erase(id)
		if mods:
			mods.unregister_source(SOURCE_PREFIX + id)
		synergy_changed.emit(id, false)
		if not quiet and _defs.has(id):
			_report(id, false)
	if mods and not ids.is_empty():
		mods.refresh("Synergies reloaded")


func _report(id: String, active: bool) -> void:
	var intel := get_node_or_null(^"/root/Intel")
	if intel == null or not intel.has_method("post"):
		return
	var d: Dictionary = _defs[id]
	if active:
		intel.post("synergy", "Synergy activated: %s. %s" % [d.name, describe_effects(id)], {"synergy_id": id, "active": true})
	else:
		var why := get_missing(id).map(func(m): return "%s %s" % [m.name, m.why])
		intel.post("synergy", "Synergy deactivated: %s (%s)." % [d.name, ", ".join(why)], {"synergy_id": id, "active": false})


## The synergy's effects as text, e.g. "+15% Passive Data generation, ×1.2 AI
## growth" (effects on stats no system reads yet say "(not active yet)").
func describe_effects(id: String) -> String:
	var mods := get_node_or_null(^"/root/Modifiers")
	var parts := PackedStringArray()
	for m in _defs.get(id, {}).get("modifiers", []):
		var label: String = mods.get_label(m.target) if mods else String(m.target)
		var v: float = m.value
		var s: String
		match m.operation:
			"percent": s = "%s%s%% %s" % ["−" if v < 0.0 else "+", _num(absf(v)), label]
			"multiply": s = "×%s %s" % [_num(v), label]
			_: s = "%s%s %s" % ["−" if v < 0.0 else "+", _num(absf(v)), label]
		if mods and not mods.is_active(m.target):
			s += " (not active yet)"
		parts.append(s)
	return ", ".join(parts)


static func _num(v: float) -> String:
	v = snappedf(v, 0.01)
	return str(int(v)) if v == roundf(v) else str(v)
