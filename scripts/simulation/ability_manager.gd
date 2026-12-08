extends Node
## The universal ability manager (Phase 10): holds every active ability's
## definition (AbilityDefinition, loaded from data/abilities/abilities.json)
## and decides whether the player may use one right now.
##
## Registered as the autoload "Abilities". Pure simulation code, no
## interface. Abilities are separate from upgrades: upgrades (the "Upgrades"
## global) are permanent modifications to the AI; abilities are actions the
## player activates. One manager handles every ability from its data; there
## is no per-ability code.
##
## Validation (get_problems / can_use) checks, in this order:
##   1. the ability exists
##   2. prerequisites: its required upgrade is owned (a level gained, not just
##      being researched), and, when a target country is given, the player's
##      AI influence there reaches its influence requirement
##   3. cooldown: none left
##   4. resource costs: the player has enough Data, Compute and Energy
## Each problem comes back as {"code", "message"} so the interface can show
## why an ability can't be used. use() applies an ability's effect to a
## target (spending, starting its cooldown and Exposure are for later steps).
##
## Cooldowns are counted in simulated hours: one hour comes off every
## remaining cooldown on each SimClock.sim_tick (paused = no ticks = cooldowns
## don't run down; the same at any speed). They are cleared when the player
## starts a new game.

const ABILITY_DEFINITION := preload("res://scripts/simulation/ability_definition.gd")
## Where the ability definitions come from.
const ABILITIES_PATH := "res://data/abilities/abilities.json"

## Problem codes returned by get_problems().
const UNKNOWN := &"unknown"
const REQUIRED_UPGRADE := &"required_upgrade"
const INFLUENCE := &"influence"
const COOLDOWN := &"cooldown"
const NOT_ENOUGH := {&"data": &"data", &"compute": &"compute", &"energy": &"energy"}

## Emitted after definitions are (re)loaded.
signal abilities_loaded(count: int)
## Emitted after an ability is used: its target, and the Health change that
## actually landed (after Resilience; 0 if the sector was already at 0).
signal ability_used(ability_id: String, country_id: String, sector_id: StringName, health_change: float)
## Emitted when an ability's cooldown changes (set, or counted down by a tick).
signal cooldown_changed(ability_id: String, hours_left: int)

var source_path: String = ""

var _defs := {}                       # id -> AbilityDefinition
var _order := PackedStringArray()     # ids in file order
var _problems := PackedStringArray()  # load problems
var _cooldowns := {}                  # id -> simulated hours left (only ids above 0)


func _ready() -> void:
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): advance_cooldowns())
	var player := get_node_or_null(^"/root/Player")
	if player:
		player.player_reset.connect(clear_cooldowns)
	load_file(ABILITIES_PATH)
	print("Abilities: loaded %d ability definition(s) from %s%s" % [_order.size(), source_path,
		"" if _problems.is_empty() else " with %d problem(s)" % _problems.size()])
	for p in _problems:
		print("Abilities:   ", p)


# --- Definitions ----------------------------------------------------------------

## Replaces all definitions with the ones in `path`. Returns the number loaded.
func load_file(path: String) -> int:
	source_path = path
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("abilities")) != TYPE_ARRAY:
		_defs.clear()
		_order.clear()
		_problems = PackedStringArray(["cannot read an \"abilities\" list from %s" % path])
		push_error("Abilities: " + _problems[0])
		abilities_loaded.emit(0)
		return 0
	return load_entries(parsed.abilities)


## Replaces all definitions with the given list of dictionaries (the same
## shape as the file's "abilities" list). Returns the number loaded.
func load_entries(entries: Array) -> int:
	_defs.clear()
	_order.clear()
	_problems.clear()
	var upgrades := get_node_or_null(^"/root/Upgrades")
	for i in entries.size():
		var e = entries[i]
		if typeof(e) != TYPE_DICTIONARY:
			_problems.append("entry %d skipped: not an object" % (i + 1))
			continue
		var d = ABILITY_DEFINITION.from_dict(e)
		if d.id.is_empty():
			_problems.append("entry %d skipped: missing id" % (i + 1))
			continue
		if _defs.has(d.id):
			_problems.append("entry %d skipped: id '%s' is already used" % [i + 1, d.id])
			continue
		_defs[d.id] = d
		_order.append(d.id)
	for id in _order:
		var d = _defs[id]
		_problems.append_array(d.validate())
		if d.required_upgrade != "" and upgrades and not upgrades.has_upgrade(d.required_upgrade):
			_problems.append("'%s': required upgrade '%s' doesn't exist" % [id, d.required_upgrade])
	for id in _cooldowns.keys():
		if not _defs.has(id):
			_cooldowns.erase(id)
	abilities_loaded.emit(_order.size())
	return _order.size()


## Number of abilities loaded.
func get_count() -> int:
	return _order.size()


func has_ability(id: String) -> bool:
	return _defs.has(id)


## The definition with this id (an AbilityDefinition), or null.
func get_definition(id: String) -> RefCounted:
	return _defs.get(id)


## All ability ids, in file order (a copy).
func get_ids() -> PackedStringArray:
	return _order.duplicate()


## Problems found when loading (empty if none).
func get_load_problems() -> PackedStringArray:
	return _problems.duplicate()


# --- Cooldowns -------------------------------------------------------------------

## Simulated hours before the ability can be used again (0 = ready).
func get_cooldown_remaining(id: String) -> int:
	return _cooldowns.get(id, 0)


## True if the ability is cooling down.
func is_on_cooldown(id: String) -> bool:
	return get_cooldown_remaining(id) > 0


## Sets an ability's remaining cooldown in simulated hours (0 = ready).
## Unknown ids are ignored. Used when an ability is activated (later steps).
func set_cooldown(id: String, hours: int) -> void:
	if not _defs.has(id):
		return
	hours = maxi(0, hours)
	if hours == get_cooldown_remaining(id):
		return
	if hours > 0:
		_cooldowns[id] = hours
	else:
		_cooldowns.erase(id)
	cooldown_changed.emit(id, hours)


## Takes one simulated hour off every remaining cooldown (file order).
## Called on every sim tick.
func advance_cooldowns() -> void:
	for id in _order:
		if _cooldowns.has(id):
			set_cooldown(id, _cooldowns[id] - 1)


## Clears every cooldown (a new game).
func clear_cooldowns() -> void:
	for id in _cooldowns.keys():
		set_cooldown(id, 0)


# --- Validation ------------------------------------------------------------------

## Why the player can't use this ability right now: a list of
## {"code": StringName, "message": String}, empty if nothing stands in the
## way. `target_country` (optional) is checked against the influence
## requirement; without one, that check is left for when a target is chosen.
func get_problems(id: String, target_country: String = "") -> Array:
	var out := []
	var d = _defs.get(id)
	if d == null:
		out.append({"code": UNKNOWN, "message": "Unknown ability '%s'" % id})
		return out
	# Prerequisites
	if d.required_upgrade != "":
		var upgrades := get_node_or_null(^"/root/Upgrades")
		if upgrades == null or upgrades.get_level(d.required_upgrade) < 1:
			out.append({"code": REQUIRED_UPGRADE, "message": "Requires %s" % _upgrade_name(d.required_upgrade)})
	if target_country != "" and d.influence_requirement > 0.0:
		var world := get_node_or_null(^"/root/WorldState")
		var c = world.get_country(target_country) if world else null
		var have: float = c.ai_influence if c else 0.0
		if have < d.influence_requirement:
			out.append({"code": INFLUENCE, "message": "Needs %s%% AI influence in the target (has %s%%)" % [_num(d.influence_requirement), _num(snappedf(have, 0.1))]})
	# Cooldown
	var left := get_cooldown_remaining(id)
	if left > 0:
		out.append({"code": COOLDOWN, "message": "Cooling down: %d simulated hour%s left" % [left, "" if left == 1 else "s"]})
	# Resource costs
	var player := get_node_or_null(^"/root/Player")
	var state = player.get_state() if player else null
	var costs: Dictionary = d.get_costs()
	for r in costs:
		var need: float = costs[r]
		if need <= 0.0:
			continue
		var have: float = state.get_value(StringName(r)) if state else 0.0
		if have < need:
			out.append({"code": NOT_ENOUGH[StringName(r)], "message": "Not enough %s: needs %s, has %s" % [String(r).capitalize(), _num(need), _num(floorf(have))]})
	return out


## True if nothing stands in the way of using the ability now (see get_problems).
func can_use(id: String, target_country: String = "") -> bool:
	return get_problems(id, target_country).is_empty()


# --- Damage ----------------------------------------------------------------------

## Base damage of a sector ability: its effect_strength, the Health it
## removes before any modifier (0 if unknown).
func get_base_damage(id: String) -> float:
	var d = _defs.get(id)
	return d.effect_strength if d else 0.0


## Adjusted damage of a sector ability against one sector: its base damage
## after that sector's modifiers (today: Resilience), the Health it would
## actually remove from a healthy sector. Uses the same calculation as use()
## (SectorState.apply_resilience). -1 if the ability, country or sector is
## unknown.
func get_adjusted_damage(id: String, country_id: String, sector_id: StringName) -> float:
	var d = _defs.get(id)
	var world := get_node_or_null(^"/root/WorldState")
	var c = world.get_country(country_id) if world and d else null
	var s = c.get_sector(sector_id) if c else null
	if s == null:
		return -1.0
	return -s.apply_resilience(-d.effect_strength)


# --- Use -------------------------------------------------------------------------

## Uses an ability on a target. For target type "selected_sector" the target
## is one sector (sector_id) of one country (country_id): the sector loses
## the ability's effect_strength in Health, through
## WorldState.change_sector_health, so the sector's Resilience weakens it like
## any incoming negative effect (strength 10 at Resilience 20 lands as −8).
##
## Returns true if used. Returns false and changes nothing if the ability is
## unknown, the target is missing or unknown, or (unless `force`) anything
## in get_problems stands in the way. `force` skips those checks; it is for
## debug tools only.
##
## Only the effect happens so far: costs aren't spent, no cooldown starts,
## no Exposure is gained, and the duration isn't used yet (later steps).
func use(id: String, country_id: String, sector_id: StringName, force := false) -> bool:
	var d = _defs.get(id)
	if d == null:
		return false
	var world := get_node_or_null(^"/root/WorldState")
	var c = world.get_country(country_id) if world else null
	if c == null or c.get_sector(sector_id) == null:
		return false
	if not force and not can_use(id, country_id):
		return false
	match d.target_type:
		"selected_sector":
			var before: float = c.get_sector(sector_id).health
			var after: float = world.change_sector_health(country_id, sector_id, -d.effect_strength)
			ability_used.emit(id, country_id, sector_id, after - before)
		_:
			return false
	return true


func _upgrade_name(upgrade_id: String) -> String:
	var upgrades := get_node_or_null(^"/root/Upgrades")
	var u = upgrades.get_definition(upgrade_id) if upgrades else null
	return u.name if u and u.name != "" else upgrade_id


## "10" for whole numbers, "2.5" otherwise.
static func _num(v: float) -> String:
	return str(int(v)) if v == roundf(v) else str(v)
