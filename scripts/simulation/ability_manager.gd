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
## target, spends its costs, raises Exposure and starts its cooldown.
##
## Cooldowns are counted in simulated hours: one hour comes off every
## remaining cooldown on each SimClock.sim_tick (paused = no ticks = cooldowns
## don't run down; the same at any speed). They are cleared when the player
## starts a new game.
##
## Influence abilities: influence_gain adds AI influence to the target
## country at once, weakened by its Security exactly as influence growth is
## (× (1 − security_resistance × Security / 100), config/player_config.tres),
## the way Resilience weakens damage. Conditions on the target country:
## target_influence_below (not yet reached) and neighbor_influence_min (it
## borders an influenced country).
##
## Timed effects: an ability with "modifiers" starts a timed effect lasting
## its duration in simulated hours (counted down on each sim tick, like
## cooldowns). While active its modifiers count in the Modifiers global:
## everywhere for a "global" ability, only for the target country otherwise.
## Using it again on the same target restarts the timer (no stacking).
## Cleared on a new game.
##
## AI management: resource_gains give the player resources (never above a
## limit; refused when every one is already full). AI status effects
## (data/abilities/ai_status_effects.json) are timed effects on the player's
## AI itself, positive or negative, made of modifiers like ability effects
## (e.g. Overclock's Overheating: faster Integrity decay); an ability places
## one with ai_status_effect, and purges_negative_effects removes negative
## ones. Ability strength: the "ability_strength" modifier (×1 normally,
## ×1.3 while Overclock is active) scales every ability's immediate
## strength (damage, Stress, influence and resource gains) before the
## target's own modifiers (Resilience, Security). A target_type "ability"
## ability (Cognitive Reset) is aimed at another unlocked ability, given by
## id as the target.
##
## Catastrophes: world events (data/world/world_events.json) are timed
## world-wide crises made of modifiers (world_recovery, stability_drain,
## sector_decay, crisis_growth…), read by WorldState. An ability starts one
## from its world_events list (chosen at random, seeded, if several); a world
## meter reaching a threshold can start one too. Each start is reported in
## the Intel feed. meter_changes move world meters (WorldState) on use;
## global_influence_requirement restricts the strongest abilities to an AI
## that already has that much global influence.

## Phase 20: the fields a saved game stores (see SaveManager).
const SAVE_FIELDS := ["_used_once", "_cooldowns", "_rng_uses", "_history", "_effects"]

const ABILITY_DEFINITION := preload("res://scripts/simulation/ability_definition.gd")
## Where the ability definitions come from.
const ABILITIES_PATH := "res://data/abilities/abilities.json"

## Problem codes returned by get_problems().
const UNKNOWN := &"unknown"
const REQUIRED_UPGRADE := &"required_upgrade"
const INFLUENCE := &"influence"
const COOLDOWN := &"cooldown"
const WEAKENED := &"weakened"
const TARGET_INFLUENCE := &"target_influence"
const NEIGHBOR_INFLUENCE := &"neighbor_influence"
const FULL_INFLUENCE := &"full_influence"
const FULL_RESOURCES := &"full_resources"
const NOTHING_TO_PURGE := &"nothing_to_purge"
## (Step 336) Refused by an active AI status (e.g. the AI Rebellion).
const AI_REFUSES := &"ai_refuses"
## (Step 337) Needs an AI status that isn't active.
const NEEDS_AI_STATUS := &"needs_ai_status"
## (Step 351) Endgame-only, or already used this campaign.
const NEEDS_ENDGAME := &"needs_endgame"
const ALREADY_USED := &"already_used"
## (Step 360) The AI's Autonomy is below the ability's min_autonomy.
const NEEDS_AUTONOMY := &"needs_autonomy"
var _used_once := {}                  # ability id -> true (once-per-campaign abilities used)
const TARGET_ABILITY := &"target_ability"
const GLOBAL_INFLUENCE := &"global_influence"
## Where the world event definitions come from.
const WORLD_EVENTS_PATH := "res://data/world/world_events.json"
## Where the AI status effect definitions come from.
const AI_STATUS_PATH := "res://data/abilities/ai_status_effects.json"
const PLAYER_STATE := preload("res://scripts/simulation/player_state.gd")
## Reason recorded in the resource history when an ability raises Exposure.
const EXPOSURE_REASON := "Used %s"
const NOT_ENOUGH := {&"data": &"data", &"compute": &"compute", &"energy": &"energy"}

## Emitted after definitions are (re)loaded.
signal abilities_loaded(count: int)
## Emitted after an ability is used: its target (sector_id &"" for a whole
## country or several chosen sectors), and the total Health change that actually landed at once (after Resilience; 0 if the sector was already at
## 0, or for an ability that places a status effect instead).
signal ability_used(ability_id: String, country_id: String, sector_id: StringName, health_change: float)
## A (non-debug) use was refused and nothing changed (Phase 22: the rejected
## action sound).
signal use_refused(ability_id: String)
## Emitted when the activation history changes (a use recorded, or cleared).
signal history_changed()
## Emitted when an ability's cooldown changes (set, or counted down by a tick).
signal cooldown_changed(ability_id: String, hours_left: int)
## Emitted when a timed effect starts, restarts or ends.
signal effects_changed()
## (Step 330) An AI status effect ended: "expired" or "removed" (e.g. by
## Memory Purge). Not emitted when a new game clears everything.
signal ai_status_ended(effect_id: String, how: String)

var source_path: String = ""

var _defs := {}                       # id -> AbilityDefinition
var _order := PackedStringArray()     # ids in file order
var _problems := PackedStringArray()  # load problems
var _cooldowns := {}                  # id -> simulated hours left (only ids above 0)
var _using := false                   # true while an activation is in progress
var _rng_uses := 0                    # seeds random results (see _rng)
var _history := []                    # recent activations, newest first (see get_history)
var _effects := []                    # active timed effects (see get_active_effects)
var _ai_status_defs := {}             # id -> AI status effect definition
var _world_event_defs := {}           # id -> world event definition

## How many recent activations get_history() keeps.
@export var history_limit: int = 10


func _ready() -> void:
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): advance_cooldowns())
		clock.sim_tick.connect(func(_d, _h, _t): advance_effects())
	var player := get_node_or_null(^"/root/Player")
	if player:
		player.player_reset.connect(clear_cooldowns)
		player.player_reset.connect(clear_history)
		player.player_reset.connect(clear_effects)
		player.player_reset.connect(func(): _used_once.clear())
	load_ai_status_effects(AI_STATUS_PATH)
	load_world_events(WORLD_EVENTS_PATH)
	var world := get_node_or_null(^"/root/WorldState")
	if world and world.has_signal("meter_threshold_crossed"):
		world.meter_threshold_crossed.connect(func(_m, _at, _text, ev): if ev != "": start_world_event(ev, "meter"))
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
		var world := get_node_or_null(^"/root/WorldState")
		if d.applies_status_effect() and world and world.get_status_effect_definition(StringName(d.status_effect)).is_empty():
			_problems.append("'%s': status effect '%s' doesn't exist" % [id, d.status_effect])
		for ev in d.world_events:
			if not _world_event_defs.has(ev):
				_problems.append("'%s': world event '%s' doesn't exist" % [id, ev])
		if d.ai_status_effect != "" and not _ai_status_defs.has(d.ai_status_effect):
			_problems.append("'%s': AI status effect '%s' doesn't exist" % [id, d.ai_status_effect])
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
## Unknown ids are ignored. use() calls it when an ability is used.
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


## The cooldown a use would start now (Step 330): the ability's cooldown ×
## the "ability_cooldown" modifiers (e.g. +50% during Processing Lag),
## rounded up, at least 1 if it has one. Fixed when the cooldown starts:
## it keeps that length even after the modifiers end.
func get_cooldown_hours(id: String) -> int:
	var d = _defs.get(id)
	if d == null or d.cooldown <= 0:
		return 0
	var mods := get_node_or_null(^"/root/Modifiers")
	var f: float = maxf(0.0, mods.get_value("ability_cooldown", 1.0)) if mods else 1.0
	return maxi(1, ceili(d.cooldown * f - 1e-9))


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
## `target` (optional, a sector id or list, as for use()) is checked against
## target_health_below (the target must already be weakened).
func get_problems(id: String, target_country: String = "", target: Variant = null) -> Array:
	var out := []
	var d = _defs.get(id)
	if d == null:
		out.append({"code": UNKNOWN, "message": "Unknown ability '%s'" % id})
		return out
	if not d.needs_country():
		target_country = ""   # aimed at the AI itself or an ability: no target country
	# Prerequisites
	if d.required_upgrade != "":
		var upgrades := get_node_or_null(^"/root/Upgrades")
		if upgrades == null or upgrades.get_level(d.required_upgrade) < 1:
			out.append({"code": REQUIRED_UPGRADE, "message": "Requires %s" % _upgrade_name(d.required_upgrade)})
	if d.required_unlock != "" and not _unlock_active(d.required_unlock):
		out.append({"code": REQUIRED_UPGRADE, "message": "Requires %s" % _unlock_source_name(d.required_unlock)})
	if target_country != "" and d.influence_requirement > 0.0:
		var world := get_node_or_null(^"/root/WorldState")
		var c = world.get_country(target_country) if world else null
		var have: float = c.ai_influence if c else 0.0
		if have < d.influence_requirement:
			out.append({"code": INFLUENCE, "message": "Needs %s%% AI influence in the target (has %s%%)" % [_num(d.influence_requirement), _num(snappedf(have, 0.1))]})
	if target_country != "" and target != null and d.target_health_below > 0.0 and d.needs_sector_choice():
		var world := get_node_or_null(^"/root/WorldState")
		var c = world.get_country(target_country) if world else null
		for sid in get_target_sectors(id, target_country, target):
			var h: float = c.get_sector(sid).health
			if h >= d.target_health_below:
				out.append({"code": WEAKENED, "message": "Target must already be weakened: %s Health %s (needs below %s)" % [world.get_sector_name(sid), _num(floorf(h)), _num(d.target_health_below)]})
	if target_country != "":
		out.append_array(_influence_problems(d, target_country))
	if d.targets_ability() and target != null:
		out.append_array(_ability_target_problems(d, String(target)))
	if d.gives_resources() and get_resource_gains(id).values().all(func(g): return g.amount <= 0.0):
		out.append({"code": FULL_RESOURCES, "message": "Already at maximum: %s" % ", ".join(d.resource_gains.keys().map(func(r): return String(r).capitalize()))})
	if d.global_influence_requirement > 0.0:
		var world := get_node_or_null(^"/root/WorldState")
		var g: float = world.get_global_ai_influence() if world else 0.0
		if g < d.global_influence_requirement:
			out.append({"code": GLOBAL_INFLUENCE, "message": "Needs %s%% global AI influence (has %s%%)" % [_num(d.global_influence_requirement), _num(snappedf(g, 0.1))]})
	if d.purges_negative_effects > 0 and get_negative_ai_effects().is_empty():
		out.append({"code": NOTHING_TO_PURGE, "message": "No negative AI status effect to remove"})
	for e in _effects:   # Step 336: an AI status can refuse abilities
		if e.kind == "ai_status" and blocks_ability(e.effect_id, d):
			out.append({"code": AI_REFUSES, "message": "The AI refuses: %s (%d h left)" % [e.name, e.remaining]})
	if d.requires_endgame:
		var eg := get_node_or_null(^"/root/Endgame")
		if eg == null or not eg.is_active():
			out.append({"code": NEEDS_ENDGAME, "message": "Only during the endgame (Global Collapse above 75%)"})
	if d.once_per_campaign and _used_once.has(d.id):
		out.append({"code": ALREADY_USED, "message": "Already used this campaign"})
	if d.min_autonomy > 0.0:
		var pl := get_node_or_null(^"/root/Player")
		var au: float = pl.get_state().autonomy if pl else 0.0
		if au < d.min_autonomy:
			out.append({"code": NEEDS_AUTONOMY, "message": "Needs Autonomy %s (now %s)" % [str(snappedf(d.min_autonomy, 0.1)), str(snappedf(au, 0.1))]})
	if d.requires_ai_status != "" and not _effects.any(func(e): return e.kind == "ai_status" and e.effect_id == d.requires_ai_status):
		out.append({"code": NEEDS_AI_STATUS, "message": "Only during %s" % _ai_status_defs.get(d.requires_ai_status, {}).get("name", d.requires_ai_status)})
	# Cooldown
	var left := get_cooldown_remaining(id)
	if left > 0:
		out.append({"code": COOLDOWN, "message": "Cooling down: %d simulated hour%s left" % [left, "" if left == 1 else "s"]})
	# Resource costs
	var player := get_node_or_null(^"/root/Player")
	var state = player.get_state() if player else null
	var costs: Dictionary = get_costs(d.id)
	for r in costs:
		var need: float = costs[r]
		if need <= 0.0:
			continue
		var have: float = state.get_value(StringName(r)) if state else 0.0
		if have < need:
			out.append({"code": NOT_ENOUGH[StringName(r)], "message": "Not enough %s: needs %s, has %s" % [String(r).capitalize(), _num(need), _num(floorf(have))]})
	return out


# Problems with the ability an "ability" ability is aimed at.
func _ability_target_problems(d, target_id: String) -> Array:
	var out := []
	var t = _defs.get(target_id)
	if target_id == "" or t == null:
		out.append({"code": TARGET_ABILITY, "message": "Choose an ability on cooldown"})
	elif target_id == d.id:
		out.append({"code": TARGET_ABILITY, "message": "%s can't target itself" % d.name})
	elif not is_unlocked(target_id):
		out.append({"code": TARGET_ABILITY, "message": "%s isn't unlocked (requires %s)" % [t.name, _upgrade_name(t.required_upgrade)]})
	elif get_cooldown_remaining(target_id) <= 0:
		out.append({"code": TARGET_ABILITY, "message": "%s isn't cooling down" % t.name})
	return out


## True if the player has the ability's required upgrade (or it needs none).
func is_unlocked(id: String) -> bool:
	var d = _defs.get(id)
	if d == null:
		return false
	if d.required_unlock != "" and not _unlock_active(d.required_unlock):
		return false
	if d.required_upgrade == "":
		return true
	var upgrades := get_node_or_null(^"/root/Upgrades")
	return upgrades != null and upgrades.get_level(d.required_upgrade) >= 1


## Phase 21 audit: whether a Modifiers "unlock" target is active now (an owned,
## enabled upgrade grants it), through the central modifier manager.
func _unlock_active(target: String) -> bool:
	var mods := get_node_or_null(^"/root/Modifiers")
	return mods != null and mods.is_unlocked(target)


## The name of the upgrade whose "unlock" modifier grants the target (for
## "Requires …" messages); the target itself if none does.
func _unlock_source_name(target: String) -> String:
	var upgrades := get_node_or_null(^"/root/Upgrades")
	if upgrades:
		for uid in upgrades.get_ids():
			for m in upgrades.get_definition(uid).modifiers:
				if String(m.get("operation", "")) == "unlock" and String(m.get("target", "")) == target:
					return _upgrade_name(uid)
	return target


## Phase 21 audit: opposition resistance (0–100%, "opposition_resistance":
## Aegis Network +20, Adaptive Shield +30 for 48 h) weakens the player's
## counter-opposition effects (abilities with counter_opposition) by that
## percentage, fixed when the ability is used. A multiplier moves toward ×1
## (×0.5 at 20% resistance counts as ×0.6); an add or percent shrinks.
func get_opposition_resistance() -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	return clampf(mods.get_value("opposition_resistance", 0.0), 0.0, 100.0) if mods else 0.0


func resisted_modifiers(d) -> Array:
	var out: Array = d.modifiers.duplicate(true)
	if not d.counter_opposition:
		return out
	var k := 1.0 - get_opposition_resistance() / 100.0
	for m in out:
		if m.operation == "multiply":
			m.value = 1.0 - (1.0 - float(m.value)) * k
		elif m.operation in ["add", "percent"]:
			m.value = float(m.value) * k
	return out


## Unlocked abilities (other than `except`) with a cooldown running, in file
## order: what Cognitive Reset can be aimed at.
func get_resettable_ids(except: String = "") -> PackedStringArray:
	var out := PackedStringArray()
	for id in _order:
		if id != except and is_unlocked(id) and get_cooldown_remaining(id) > 0:
			out.append(id)
	return out


# --- Costs ------------------------------------------------------------------------

## What the ability costs now: its Data, Compute and Energy costs from the
## data, times the "ability_cost" modifier (Ã—1 normally; Ã—0.9 with the
## Efficient Destruction synergy). Used for every check, preview and spend.
## {} if unknown.
func get_costs(id: String) -> Dictionary:
	var d = _defs.get(id)
	if d == null:
		return {}
	var mods := get_node_or_null(^"/root/Modifiers")
	var f: float = maxf(0.0, mods.get_value("ability_cost", 1.0)) if mods else 1.0
	var out: Dictionary = d.get_costs()
	for r in out:
		out[r] = out[r] * f
	return out


# --- Ability strength and resource gains -----------------------------------------

## Multiplier on every ability's immediate strength from the "ability_strength"
## modifier (1 = normal; 1.3 while Overclock is active). Never below 0.
## For an offensive ability (pass its id) also × "offensive_strength" (Step 377).
func get_strength_factor(ability_id: String = "") -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods == null:
		return 1.0
	var f := maxf(0.0, mods.get_value("ability_strength", 1.0))
	var d = _defs.get(ability_id)
	if d != null and d.offensive:
		f *= maxf(0.0, mods.get_value("offensive_strength", 1.0))
	return f


## Strength of an ability used on one country: get_strength_factor() × that
## country's "incoming_ability_strength" (×1 normally; ×0.5 while Digital
## Sanctuary protects its region). Global abilities ("" country): as
## get_strength_factor().
func get_strength_factor_for(country_id: String, ability_id: String = "") -> float:
	var base := get_strength_factor(ability_id)
	if country_id == "":
		return base
	var mods := get_node_or_null(^"/root/Modifiers")
	return base * (maxf(0.0, mods.get_value_for("incoming_ability_strength", country_id, 1.0)) if mods else 1.0)


## What a use would give: {resource: {"base", "amount" (what would actually be
## added: base × ability strength, cut at the resource's limit), "before",
## "after"}}. {} if unknown or it gives nothing.
func get_resource_gains(id: String) -> Dictionary:
	var d = _defs.get(id)
	var player := get_node_or_null(^"/root/Player")
	var state = player.get_state() if player else null
	var out := {}
	if d == null or state == null:
		return out
	var trial = state.copy()
	for r in d.resource_gains:
		var base: float = d.resource_gains[r]
		var before: float = trial.get_value(StringName(r))
		trial.set_value(StringName(r), before + base * get_strength_factor(id))
		var after: float = trial.get_value(StringName(r))
		out[r] = {"base": base, "amount": after - before, "before": before, "after": after}
	return out


# --- World events ----------------------------------------------------------------

## Replaces the world event definitions with the ones in `path`
## ({"events": [{"id", "name", "description", "duration_ticks", "modifiers"}]}).
func load_world_events(path: String) -> int:
	_world_event_defs.clear()
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("events")) != TYPE_ARRAY:
		push_error("Abilities: cannot read an \"events\" list from %s" % path)
		return 0
	for e in parsed.events:
		if typeof(e) != TYPE_DICTIONARY or String(e.get("id", "")) == "":
			continue
		var mods := []
		for m in e.get("modifiers", []):
			if typeof(m) == TYPE_DICTIONARY:
				mods.append({"target": String(m.get("target", "")), "operation": String(m.get("operation", "")), "value": float(m.get("value", 0.0))})
		_world_event_defs[String(e.id)] = {"id": String(e.id), "name": String(e.get("name", e.id)), "description": String(e.get("description", "")),
			"duration_ticks": maxi(1, int(e.get("duration_ticks", 1))), "modifiers": mods}
	return _world_event_defs.size()


## Every world event id.
func get_world_event_ids() -> Array:
	return _world_event_defs.keys()


## A world event's definition (a copy), or {}.
func get_world_event_definition(event_id: String) -> Dictionary:
	return _world_event_defs.get(event_id, {}).duplicate(true)


## Starts a world event for its duration (already active: the timer restarts,
## no stacking) and reports it in the Intel feed. `source` is what started it
## (an ability id, or "meter"). Returns false if unknown.
func start_world_event(event_id: String, source: String = "") -> bool:
	var def: Dictionary = _world_event_defs.get(event_id, {})
	if def.is_empty():
		return false
	var found := false
	for e in _effects:
		if e.kind == "world_event" and e.effect_id == event_id:
			e.remaining = def.duration_ticks
			_register_effect(e)   # restart its modifiers' duration too
			found = true
	if not found:
		_effects.append({"kind": "world_event", "ability_id": source, "effect_id": event_id, "name": def.name, "country": "",
			"modifiers": def.modifiers.duplicate(true), "remaining": def.duration_ticks, "negative": false})
		_register_effect(_effects.back())
		_refresh_modifiers(def.name)
	effects_changed.emit()
	var intel := get_node_or_null(^"/root/Intel")
	if intel and intel.has_method("post"):
		intel.post("world_event", "World event: %s (%d h). %s" % [def.name, def.duration_ticks, def.description], {"event_id": event_id})
	return true


## Active world events (copies), oldest first.
func get_world_events() -> Array:
	return _effects.filter(func(e): return e.kind == "world_event").map(func(e): return e.duplicate(true))


## Hours left on a world event (0 if not active).
func get_world_event_remaining(event_id: String) -> int:
	for e in _effects:
		if e.kind == "world_event" and e.effect_id == event_id:
			return e.remaining
	return 0


# --- AI status effects -----------------------------------------------------------

## Replaces the AI status effect definitions with the ones in `path`
## ({"effects": [{"id", "name", "negative", "duration_ticks", "modifiers"}]}).
## Returns the number loaded.
func load_ai_status_effects(path: String) -> int:
	_ai_status_defs.clear()
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("effects")) != TYPE_ARRAY:
		push_error("Abilities: cannot read an \"effects\" list from %s" % path)
		return 0
	for e in parsed.effects:
		if typeof(e) != TYPE_DICTIONARY or String(e.get("id", "")) == "":
			continue
		var mods := []
		for m in e.get("modifiers", []):
			if typeof(m) == TYPE_DICTIONARY:
				mods.append({"target": String(m.get("target", "")), "operation": String(m.get("operation", "")), "value": float(m.get("value", 0.0))})
		_ai_status_defs[String(e.id)] = {"id": String(e.id), "name": String(e.get("name", e.id)), "negative": bool(e.get("negative", false)),
			"duration_ticks": maxi(1, int(e.get("duration_ticks", 1))), "modifiers": mods, "description": String(e.get("description", "")),
			"blocks_offensive_abilities": bool(e.get("blocks_offensive_abilities", false)), "blocked_abilities": Array(e.get("blocked_abilities", []))}
	return _ai_status_defs.size()


## Every AI status effect id.
func get_ai_status_ids() -> Array:
	return _ai_status_defs.keys()


## An AI status effect's definition (a copy), or {} if unknown.
func get_ai_status_definition(effect_id: String) -> Dictionary:
	return _ai_status_defs.get(effect_id, {}).duplicate(true)


## Places an AI status effect on the player's AI for `duration` simulated
## hours (-1 = its own duration_ticks). Already active: the timer restarts
## (no stacking). Returns false if unknown.
func apply_ai_status_effect(effect_id: String, duration: int = -1, source: String = "") -> bool:
	var def: Dictionary = _ai_status_defs.get(effect_id, {})
	if def.is_empty():
		return false
	var hours: int = def.duration_ticks if duration <= 0 else duration
	for e in _effects:
		if e.kind == "ai_status" and e.effect_id == effect_id:
			e.remaining = hours
			_register_effect(e)   # restart its modifiers' duration too
			effects_changed.emit()
			return true
	_effects.append({"kind": "ai_status", "ability_id": source, "effect_id": effect_id, "name": def.name, "country": "",
		"modifiers": def.modifiers.duplicate(true), "remaining": hours, "negative": def.negative})
	_register_effect(_effects.back())
	_refresh_modifiers(def.name)
	effects_changed.emit()
	return true


## Active AI status effects (copies), oldest first.
func get_ai_status_effects() -> Array:
	return _effects.filter(func(e): return e.kind == "ai_status").map(func(e): return e.duplicate(true))


## Active negative AI status effects, the one with the most time left first
## (ties: the oldest first): the order Memory Purge removes them in.
func get_negative_ai_effects() -> Array:
	var neg := get_ai_status_effects().filter(func(e): return e.negative)
	var order := range(neg.size())
	order.sort_custom(func(a, b): return neg[a].remaining > neg[b].remaining or (neg[a].remaining == neg[b].remaining and a < b))
	return order.map(func(i): return neg[i])


## (Step 336) Whether an AI status refuses this ability: offensive abilities
## when it blocks_offensive_abilities, plus any in blocked_abilities.
func blocks_ability(status_id: String, d) -> bool:
	var sd: Dictionary = _ai_status_defs.get(status_id, {})
	if sd.is_empty() or d == null or d.removes_ai_status == status_id:
		return false
	return (sd.get("blocks_offensive_abilities", false) and d.offensive) or d.id in sd.get("blocked_abilities", [])


## Removes an active AI status effect. Returns false if not active.
func remove_ai_status_effect(effect_id: String) -> bool:
	for i in _effects.size():
		if _effects[i].kind == "ai_status" and _effects[i].effect_id == effect_id:
			_unregister_effect(_effects[i])
			_effects.remove_at(i)
			_refresh_modifiers("AI status effect removed")
			effects_changed.emit()
			ai_status_ended.emit(effect_id, "removed")
			return true
	return false


# Problems with the target country for influence abilities.
func _influence_problems(d, country_id: String) -> Array:
	var out := []
	var world := get_node_or_null(^"/root/WorldState")
	var c = world.get_country(country_id) if world else null
	if c == null:
		return out
	if d.target_influence_below > 0.0 and c.ai_influence >= d.target_influence_below:
		out.append({"code": TARGET_INFLUENCE, "message": "Target already has %s%% AI influence (must be below %s%%)" % [_num(snappedf(c.ai_influence, 0.1)), _num(d.target_influence_below)]})
	if d.neighbor_influence_min > 0.0 and get_best_neighbor_influence(country_id) < d.neighbor_influence_min:
		out.append({"code": NEIGHBOR_INFLUENCE, "message": "Target must border a country with at least %s%% AI influence" % _num(d.neighbor_influence_min)})
	if d.gives_influence() and not d.affects_sectors() and not d.has_timed_modifiers() and c.ai_influence >= c.MAX_VALUE:
		out.append({"code": FULL_INFLUENCE, "message": "Target already has 100%% AI influence"})
	return out


## The highest AI influence among the countries linked to this one in the
## connectivity graph (0 if none).
func get_best_neighbor_influence(country_id: String) -> float:
	var world := get_node_or_null(^"/root/WorldState")
	var graph = world.get_connectivity() if world else null
	if graph == null:
		return 0.0
	var best := 0.0
	for link in graph.get_neighbors(country_id):
		var n = world.get_country(link.id)
		if n:
			best = maxf(best, n.ai_influence)
	return best


# --- Influence -------------------------------------------------------------------

## How much of an influence gain gets through a country's Security (0–1):
## 1 − security_resistance × Security / 100, the same factor that slows
## influence growth and spread (config/player_config.tres). 1 if unknown.
func get_security_factor(country_id: String) -> float:
	var world := get_node_or_null(^"/root/WorldState")
	var c = world.get_country(country_id) if world else null
	if c == null:
		return 1.0
	var resistance := clampf(PLAYER_STATE.load_config().security_resistance, 0.0, 1.0)
	return clampf(1.0 - resistance * clampf(c.security, 0.0, 100.0) / 100.0, 0.0, 1.0)


## AI influence a use would add to the country: the ability's influence_gain
## (base) after ability strength and the country's Security (see
## get_security_factor). Not capped
## here; the country never goes above 100. 0 if unknown or no gain.
func get_adjusted_influence(id: String, country_id: String) -> float:
	var d = _defs.get(id)
	if d == null or not d.gives_influence():
		return 0.0
	return d.influence_gain * get_strength_factor_for(country_id, id) * get_security_factor(country_id)


# --- Timed effects ---------------------------------------------------------------

## Active timed effects (copies): {"kind" ("ability" or "ai_status"),
## "ability_id", "effect_id" (AI status effects), "name", "country" ("" =
## global), "modifiers", "remaining" (simulated hours), "negative"}, oldest first.
func get_active_effects() -> Array:
	return _effects.map(func(e): return e.duplicate(true))


## Hours left on an ability's timed effect for one target ("" = global); 0 if
## not active.
func get_effect_remaining(id: String, country_id: String = "") -> int:
	for e in _effects:
		if e.kind == "ability" and e.ability_id == id and e.country == country_id:
			return e.remaining
	return 0


## Every modifier of every active timed effect, for the Modifiers global:
## {"target", "operation", "value", "source" (ability id), "country"}.
func get_timed_modifiers() -> Array:
	var out := []
	for e in _effects:
		for m in e.modifiers:
			out.append({"target": m.target, "operation": m.operation, "value": m.value, "source": e.ability_id if e.kind == "ability" else e.effect_id, "country": e.country})
	return out


## Takes one simulated hour off every timed effect; ended ones are removed.
## Called on every sim tick (after that hour's growth and spread).
func advance_effects() -> void:
	if _effects.is_empty():
		return
	var ended := false
	for e in _effects:
		e.remaining -= 1
		ended = ended or e.remaining <= 0
	if ended:
		# Their temporary modifiers were registered with the same duration, so
		# the Modifiers engine has already removed them this tick.
		var gone: Array = _effects.filter(func(e): return e.remaining <= 0 and e.kind == "ai_status").map(func(e): return e.effect_id)
		_effects = _effects.filter(func(e): return e.remaining > 0)
		for eid in gone:
			ai_status_ended.emit(eid, "expired")
	effects_changed.emit()


## Ends an ability's timed effect early (for everywhere, or one country):
## its temporary modifiers are removed and everything recalculates at once.
## `reason` is recorded for any stat that changes. Returns false if it isn't
## active.
func end_effect(id: String, country_id: String = "", reason: String = "") -> bool:
	for i in _effects.size():
		var e: Dictionary = _effects[i]
		if e.kind == "ability" and e.ability_id == id and e.country == country_id:
			_unregister_effect(e)
			_effects.remove_at(i)
			_refresh_modifiers(reason if reason != "" else "%s ended" % e.name)
			effects_changed.emit()
			return true
	return false


## Ends every timed effect (a new game).
func clear_effects() -> void:
	if _effects.is_empty():
		return
	for e in _effects:
		_unregister_effect(e)
	_effects.clear()
	_refresh_modifiers("New game")
	effects_changed.emit()


func _start_effect(d, country_id: String) -> void:
	for e in _effects:
		if e.kind == "ability" and e.ability_id == d.id and e.country == country_id:
			e.remaining = d.duration   # restart, don't stack
			e.modifiers = resisted_modifiers(d)   # resistance as it is now
			_register_effect(e)       # restart its modifiers' duration too
			effects_changed.emit()
			return
	_effects.append({"kind": "ability", "ability_id": d.id, "effect_id": "", "name": d.name, "country": country_id, "modifiers": resisted_modifiers(d), "remaining": d.duration, "negative": false})
	_register_effect(_effects.back())
	_refresh_modifiers(EXPOSURE_REASON % d.name)
	effects_changed.emit()


## The source name a timed effect registers its temporary modifiers under,
## e.g. "ability:resonance_burst", "ability:collective_mind:SOUTHASIA",
## "ai_status:overheating", "world_event:market_panic".
static func effect_source(e: Dictionary) -> String:
	match e.kind:
		"ability":
			return "ability:%s%s" % [e.ability_id, "" if e.country == "" else ":" + e.country]
		"ai_status":
			return "ai_status:" + e.effect_id
	return "world_event:" + e.effect_id


# Registers a timed effect's modifiers with the Modifiers engine as temporary
# modifiers (global, or for its country) with its remaining duration, so the
# engine removes them by itself when it expires.
func _register_effect(e: Dictionary) -> void:
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods == null:
		return
	var source := effect_source(e)
	mods.unregister_source(source)
	for m in e.modifiers:
		mods.register_temporary(source, m.target, m.operation, m.value, e.country, e.remaining)


func _unregister_effect(e: Dictionary) -> void:
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods:
		mods.unregister_source(effect_source(e))


func _refresh_modifiers(reason: String) -> void:
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods:
		mods.refresh(reason)


## True if nothing stands in the way of using the ability now (see get_problems).
func can_use(id: String, target_country: String = "", target: Variant = null) -> bool:
	return get_problems(id, target_country, target).is_empty()


# --- Damage ----------------------------------------------------------------------

## Base damage of an ability: its effect_strength, the Health it removes in
## total before any modifier (for a country ability, split across its
## sectors; see get_base_damage_per_sector). 0 if unknown.
func get_base_damage(id: String) -> float:
	var d = _defs.get(id)
	return d.effect_strength if d else 0.0


## Adjusted damage against one sector: the ability's base damage for that
## sector (its share, for abilities that split their strength) after the
## sector's modifiers (today: Resilience), the Health it would actually remove
## from a healthy sector. Uses the same calculation as use()
## (SectorState.apply_resilience). `target` is the whole target the share is
## worked out from (a sector id or a list of them, as for use()); by default
## the sector itself. -1 if the ability, country or sector is unknown.
func get_adjusted_damage(id: String, country_id: String, sector_id: StringName, target: Variant = null) -> float:
	var d = _defs.get(id)
	var world := get_node_or_null(^"/root/WorldState")
	var c = world.get_country(country_id) if world and d else null
	var s = c.get_sector(sector_id) if c else null
	if s == null:
		return -1.0
	return -s.apply_resilience(-get_base_damage_per_sector(id, country_id, sector_id if target == null else target) * get_strength_factor_for(country_id, id))


## Base damage each target sector takes, before modifiers: the ability's
## effect_strength for a single-sector ability; for abilities that hit
## several sectors (a whole country, or several chosen sectors) the strength
## is split evenly across them (10 over 12 sectors = 0.83 each; over 3
## chosen sectors = 3.33 each). 0 if unknown or no valid target.
func get_base_damage_per_sector(id: String, country_id: String = "", target: Variant = &"") -> float:
	var d = _defs.get(id)
	if d == null:
		return 0.0
	if not d.splits_strength():
		return d.effect_strength
	var n := get_target_sectors(id, country_id, target).size()
	if n == 0 and d.targets_country():
		var world := get_node_or_null(^"/root/WorldState")
		n = world.get_sector_list().size() if world else 0
	return d.effect_strength / n if n > 0 else 0.0


## Total adjusted damage of a use on a target: the sum over every sector it
## hits, each after its own Resilience. -1 if the target is invalid.
func get_total_adjusted_damage(id: String, country_id: String, target: Variant = &"") -> float:
	var targets := get_target_sectors(id, country_id, target)
	if targets.is_empty():
		return -1.0
	var total := 0.0
	for sid in targets:
		total += get_adjusted_damage(id, country_id, sid, target)
	return total


## The sectors a use would hit, from `target` (a sector id, or a list of
## sector ids for several chosen sectors):
##   "selected_sector"   [that sector] (with a list: its last entry)
##   "selected_country"  every sector of the country, in sector list order
##                       (target ignored)
##   "selected_sectors"  the chosen sectors that exist, without repeats, in
##                       the order given; [] if none, or more than the
##                       ability's max_targets
## [] if the ability or country is unknown.
func get_target_sectors(id: String, country_id: String, target: Variant = &"") -> Array:
	var d = _defs.get(id)
	var world := get_node_or_null(^"/root/WorldState")
	var c = world.get_country(country_id) if world and d else null
	if c == null:
		return []
	var chosen := _as_sector_list(target)
	match d.target_type:
		"selected_sector":
			var sid: StringName = chosen.back() if not chosen.is_empty() else &""
			return [sid] if c.get_sector(sid) != null else []
		"selected_country":
			return c.get_sector_ids()
		"random_sector":
			return c.get_sector_ids()   # the candidates; use() picks one at random
		"selected_sectors":
			var out := []
			for sid in chosen:
				if c.get_sector(sid) != null and not out.has(sid):
					out.append(sid)
			if d.max_targets > 0 and out.size() > d.max_targets:
				return []
			return out
	return []


static func _as_sector_list(target: Variant) -> Array:
	match typeof(target):
		TYPE_ARRAY, TYPE_PACKED_STRING_ARRAY:
			return Array(target).map(func(x): return StringName(String(x)))
		TYPE_STRING, TYPE_STRING_NAME:
			return [StringName(String(target))] if String(target) != "" else []
	return []

## Exposure (percentage points) a use of this ability adds: its base
## exposure_cost times the upgrade modifiers on Exposure, "exposure_gain"
## (every rise in Exposure) and "ability_exposure" (Exposure from abilities),
## both ×1 without upgrades; never below 0. 0 if unknown.
func get_exposure_gain(id: String) -> float:
	var d = _defs.get(id)
	if d == null:
		return 0.0
	return d.exposure_cost * _effect("exposure_gain") * _effect("ability_exposure")


# Multiplier from owned upgrades for an effect target (1 = no change).
func _effect(target: String) -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	return maxf(0.0, mods.get_value(target, 1.0)) if mods else 1.0


# --- Preview ---------------------------------------------------------------------

## Everything a use of this ability on this target would do, worked out with
## the same calculations as use() but changing nothing (for the confirmation
## panel):
##   "ability":   name
##   "country":   country id
##   "sectors":   [{"id", "before", "after", "base", "adjusted"}] for an
##                immediate hit (Health now and after, base damage and damage
##                after Resilience for that sector); for a status effect,
##                [{"id", "resilience"}] of the sectors it would be placed on
##   "status_effect": {} or the effect's definition plus "duration" (hours)
##   "costs":     {resource: {"cost", "have", "after"}} for Data, Compute,
##                Energy with a cost above 0 (what a use would spend)
##   "exposure":  {"base", "gain", "before", "after"} (after stops at 100)
##   "cooldown":  hours it would start (0 = none)
##   "random":    true if it hits one random sector of the country
##   "stress":    {} or {"min", "max"} Stress added per target (before Resilience)
##   "problems":  get_problems() messages, plus target problems; empty = usable
## {} if the ability is unknown.
func preview(id: String, country_id: String, target: Variant = &"") -> Dictionary:
	var d = _defs.get(id)
	if d == null:
		return {}
	var world := get_node_or_null(^"/root/WorldState")
	var player := get_node_or_null(^"/root/Player")
	var state = player.get_state() if player else null
	if not d.needs_country():
		country_id = ""
	var targets := get_target_sectors(id, country_id, target)
	var out := {"ability": d.name, "global": d.is_global(), "strength": get_strength_factor_for(country_id, id), "gains": get_resource_gains(id), "ai_status": {}, "purge": [], "target_ability": {}, "world_events": [], "meters": {}, "influence": {}, "modifiers": d.modifiers.duplicate(true), "duration": d.duration, "country": country_id, "sectors": [], "status_effect": {}, "costs": {}, "exposure": {}, "cooldown": d.cooldown, "problems": PackedStringArray(),
		"random": d.target_type == "random_sector", "stress": {"min": d.stress_min, "max": d.stress_max} if d.adds_stress() else {}}
	if targets.is_empty() and d.needs_country():
		out.problems.append("No valid target")
	out.world_events = d.world_events.map(func(ev): return get_world_event_definition(ev)).filter(func(e): return not e.is_empty())
	var world_node := get_node_or_null(^"/root/WorldState")
	for mid in d.meter_changes:
		if world_node and world_node.get_meter_ids().has(mid):
			var before: float = world_node.get_meter(mid)
			out.meters[mid] = {"name": world_node.get_meter_definition(mid).name, "base": d.meter_changes[mid], "before": before,
				"after": clampf(before + d.meter_changes[mid] * get_strength_factor(id), 0.0, 100.0)}
	if d.ai_status_effect != "":
		var se := get_ai_status_definition(d.ai_status_effect)
		if not se.is_empty():
			se["duration"] = d.duration if d.duration > 0 else se.duration_ticks
		out.ai_status = se
	if d.purges_negative_effects > 0:
		out.purge = get_negative_ai_effects().slice(0, d.purges_negative_effects).map(func(e): return e.name)
	if d.targets_ability():
		var t = _defs.get(String(target)) if target != null else null
		if t:
			out.target_ability = {"id": t.id, "name": t.name, "remaining": get_cooldown_remaining(t.id)}
		else:
			out.problems.append("Choose an ability on cooldown")
	var c = world.get_country(country_id) if world else null
	if d.gives_influence() and c:
		var gain := get_adjusted_influence(id, country_id)
		out.influence = {"base": d.influence_gain, "adjusted": gain, "security": c.security, "factor": get_security_factor(country_id),
			"before": c.ai_influence, "after": minf(100.0, c.ai_influence + gain)}
	if d.applies_status_effect():
		var e: Dictionary = world.get_status_effect_definition(StringName(d.status_effect)) if world else {}
		if not e.is_empty():
			e["duration"] = d.duration
		else:
			out.problems.append("Status effect '%s' doesn't exist" % d.status_effect)
		out.status_effect = e
		for sid in targets:
			out.sectors.append({"id": sid, "resilience": c.get_sector(sid).get_effective_resilience()})
	elif d.effect_strength > 0.0:
		var base := get_base_damage_per_sector(id, country_id, target)
		for sid in targets:
			var s = c.get_sector(sid)
			var adjusted := get_adjusted_damage(id, country_id, sid, target)
			out.sectors.append({"id": sid, "before": s.health, "after": maxf(0.0, s.health - adjusted), "base": base, "adjusted": adjusted, "strength": get_strength_factor_for(country_id, id)})
	var costs: Dictionary = get_costs(d.id)
	for r in costs:
		if costs[r] > 0.0:
			var have: float = state.get_value(StringName(r)) if state else 0.0
			out.costs[r] = {"cost": costs[r], "have": have, "after": have - costs[r]}
	var exp_before: float = state.get_value(&"exposure") if state else 0.0
	var gain := get_exposure_gain(id)
	out.exposure = {"base": d.exposure_cost, "gain": gain, "before": exp_before, "after": minf(100.0, exp_before + gain)}
	for p in get_problems(id, country_id, target):
		out.problems.append(p.message)
	return out


# --- Use -------------------------------------------------------------------------

## Uses an ability on a target in one country (country_id). The whole
## activation is one transaction: everything is validated first, and it
## either succeeds completely or fails with nothing changed (no costs, no
## effect, no Exposure, no cooldown). `target` is a
## sector id, or a list of sector ids: "selected_sector" hits that one sector;
## "selected_sectors" hits each chosen sector (up to max_targets);
## "selected_country" hits every sector of the country (target not needed).
## For the last two the ability's strength is split evenly across them, and each
## sector's share is then treated exactly as a single-sector hit would be
## (its own Resilience applies). A status effect is placed on every sector
## unchanged (its definition, not the strength, sets what it does). An ability with a
## status_effect places that timed effect on the sector for the ability's
## duration (WorldState.apply_status_effect; Health changes then come tick by
## tick from the effect's definition). Otherwise the sector loses the
## ability's effect_strength in Health at once, through
## WorldState.change_sector_health, so the sector's Resilience weakens it like
## any incoming negative effect (strength 10 at Resilience 20 lands as −8).
##
## Returns true if used. Returns false and changes nothing if the ability is
## unknown, the target is missing or unknown, or (unless `force`) anything
## in get_problems stands in the way. `force` skips those checks; it is for
## debug tools only.
##
## A normal use also spends the ability's Data, Compute and Energy costs,
## raises Exposure by its exposure_cost (after modifiers, see
## get_exposure_gain) and starts the ability's cooldown (its full `cooldown`
## in simulated hours); a forced (debug) use does none of these.
func use(id: String, country_id: String, target: Variant = &"", force := false) -> bool:
	# One activation at a time: a use can't start while another is in
	# progress (e.g. a repeated click), so it can never run or charge twice.
	if _using:
		return false
	_using = true
	var ok := _use(id, country_id, target, force)
	_using = false
	if not ok and not force:
		use_refused.emit(id)
	return ok


# The activation as a single transaction (see the rule above use()):
#   1. validate everything; on any failure return false with nothing changed
#   2. spend all costs at once (rolled back completely if any part fails)
#   3. apply the effect to every target sector
#   4. raise Exposure and start the cooldown
#   5. announce it (ability_used)
func _use(id: String, country_id: String, target: Variant, force: bool) -> bool:
	# 1. Validate
	var d = _defs.get(id)
	if d == null:
		return false
	var world := get_node_or_null(^"/root/WorldState")
	if world == null:
		return false
	if not d.needs_country():
		country_id = ""   # aimed at the AI itself or at an ability
	var targets := get_target_sectors(id, country_id, target)
	if targets.is_empty() and d.needs_country():
		return false
	if d.targets_ability() and not _defs.has(String(target)):
		return false
	if d.ai_status_effect != "" and not _ai_status_defs.has(d.ai_status_effect):
		return false
	if d.world_events.any(func(ev): return not _world_event_defs.has(ev)):
		return false
	if d.applies_status_effect() and world.get_status_effect_definition(StringName(d.status_effect)).is_empty():
		return false   # its status effect doesn't exist
	if not force and not can_use(id, country_id, target):
		return false
	# 2. Costs: a normal use spends the ability's Data, Compute and Energy,
	# all or nothing, recorded as "Used <ability>". Debug use (force) spends
	# nothing.
	# The ability's strength is fixed at the moment it is activated, before
	# its own costs are paid (paying them can never weaken the ability itself,
	# e.g. by tipping Compute into Compute Exhaustion).
	var strength := get_strength_factor_for(country_id, id)
	if not force and not _spend_costs(d):
		return false
	# 3. Effect: every target sector (one, several chosen, or all of a
	# country's) gets the same treatment; split abilities give each its share
	# of the strength. Targets were validated above, so this can't fail.
	var c = world.get_country(country_id)
	var influence_landed := 0.0
	var rng := _rng()
	if d.target_type == "random_sector":
		targets = [targets[rng.randi() % targets.size()]]   # seeded: same state, same pick
	var share := get_base_damage_per_sector(id, country_id, target) * strength
	var landed := 0.0
	var stress_landed := 0.0
	for sid in targets:
		if d.applies_status_effect():
			# Timed status effect on the sector for the ability's duration; the
			# effect's own definition decides what each tick does (Resilience,
			# recovery modifiers and Adaptation apply as for any effect).
			world.apply_status_effect(country_id, sid, StringName(d.status_effect), d.duration)
		else:
			if share > 0.0:
				var before: float = c.get_sector(sid).health
				landed += world.change_sector_health(country_id, sid, -share) - before
		if d.adds_stress():
			# Fictional Stress: a random amount in the ability's range,
			# weakened by the sector's Resilience (a negative effect).
			var s0: float = c.get_sector(sid).stress
			world.change_sector_stress(country_id, sid, rng.randf_range(d.stress_min, d.stress_max) * strength)
			stress_landed += c.get_sector(sid).stress - s0
	# Influence: added to the target country after its Security (through
	# WorldState, so it is announced, capped at 100 and snapped at 99.95).
	if d.gives_influence():
		var i0: float = c.ai_influence
		world.change_attribute(country_id, &"ai_influence", d.influence_gain * strength * get_security_factor(country_id))
		influence_landed = c.ai_influence - i0
	# Timed modifiers: active for the ability's duration (global, or only for
	# the target country).
	if d.has_timed_modifiers():
		_start_effect(d, country_id)
	# Resources gained (after ability strength, never above a limit)
	var gained := {}
	if d.gives_resources():
		var player := get_node_or_null(^"/root/Player")
		var state = player.get_state() if player else null
		if state:
			for r in d.resource_gains:
				var v0: float = state.get_value(StringName(r))
				state.change_value(StringName(r), d.resource_gains[r] * strength, EXPOSURE_REASON % d.name)
				gained[r] = state.get_value(StringName(r)) - v0
	# AI status effects: removed (Memory Purge), then placed (Overclock's drawback)
	var purged := []
	for e in get_negative_ai_effects().slice(0, d.purges_negative_effects):
		remove_ai_status_effect(e.effect_id)
		purged.append(e.name)
	if d.ai_status_effect != "":
		apply_ai_status_effect(d.ai_status_effect, d.duration, d.id)
	if d.once_per_campaign and not force:
		_used_once[d.id] = true
	if d.removes_ai_status != "":   # Step 337: e.g. the Emergency Reset ends the rebellion
		remove_ai_status_effect(d.removes_ai_status)
	# World meters and world events (catastrophes)
	for mid in d.meter_changes:
		world.change_meter(mid, d.meter_changes[mid] * strength)
	var event_name := ""
	if not d.world_events.is_empty():
		var ev: String = d.world_events[rng.randi() % d.world_events.size()]   # seeded: same state, same event
		start_world_event(ev, d.id)
		event_name = _world_event_defs[ev].name
	# Another ability's cooldown reset (Cognitive Reset)
	var reset_name := ""
	if d.targets_ability():
		reset_name = _defs[String(target)].name
		set_cooldown(String(target), 0)
	# 4. Exposure (after Exposure modifiers, see get_exposure_gain) and the
	# cooldown (full `cooldown` in simulated hours). Debug use (force) adds
	# no Exposure and skips cooldowns both ways.
	if not force:
		var gain := get_exposure_gain(id)
		var player := get_node_or_null(^"/root/Player")
		if gain > 0.0 and player and player.get_state():
			player.get_state().change_value(&"exposure", gain, EXPOSURE_REASON % d.name)
		if d.cooldown > 0:
			set_cooldown(id, get_cooldown_hours(id))
	# 5. Record (normal uses only; debug uses aren't gameplay) and announce
	if not force:
		_record(d, country_id, targets, landed, stress_landed, influence_landed, {"gains": gained, "purged": purged, "target_ability": reset_name, "world_event": event_name,
			"ai_status": _ai_status_defs.get(d.ai_status_effect, {}).get("name", "")})
	ability_used.emit(id, country_id, targets[0] if d.target_type in ["selected_sector", "random_sector"] else &"", landed)
	return true


# --- History ---------------------------------------------------------------------

## The most recent activations, newest first, at most history_limit: each
## {"ability_id", "name", "country_id", "sectors" (the sectors hit),
## "target_type", "status_effect" (its name, or ""), "duration" (hours),
## "health_change" (total that landed at once), "day", "hour",
## "total_hours"} (copies). Only normal (gameplay) uses are recorded.
func get_history() -> Array:
	return _history.map(func(e): return e.duplicate(true))


## Forgets the history (a new game).
func clear_history() -> void:
	_rng_uses = 0
	if not _history.is_empty():
		_history.clear()
		history_changed.emit()


# A random number generator for one use, seeded from the world seed, the
# simulated hour and a use counter, so the same game state always gives the
# same random results (System Shock's sector and Stress amount).
func _rng() -> RandomNumberGenerator:
	var world := get_node_or_null(^"/root/WorldState")
	var clock := get_node_or_null(^"/root/SimClock")
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d:%d:%d" % [world.world_seed if world else 0, clock.get_total_hours() if clock else 0, _rng_uses]).hash()
	_rng_uses += 1
	return rng


func _record(d, country_id: String, targets: Array, landed: float, stress_landed: float = 0.0, influence_landed: float = 0.0, extra: Dictionary = {}) -> void:
	var clock := get_node_or_null(^"/root/SimClock")
	var world := get_node_or_null(^"/root/WorldState")
	var fx_name := ""
	if d.applies_status_effect() and world:
		fx_name = world.get_status_effect_definition(StringName(d.status_effect)).get("name", d.status_effect)
	_history.push_front({
		"ability_id": d.id, "name": d.name, "country_id": country_id,
		"sectors": targets.duplicate(), "target_type": d.target_type,
		"status_effect": fx_name, "duration": d.duration, "health_change": landed, "stress": stress_landed,
		"influence": influence_landed, "effect_hours": d.duration if d.has_timed_modifiers() else 0,
		"affects_sectors": d.affects_sectors(),
		"gains": extra.get("gains", {}), "purged": extra.get("purged", []), "target_ability": extra.get("target_ability", ""), "ai_status": extra.get("ai_status", ""), "world_event": extra.get("world_event", ""),
		"day": clock.day if clock else 0, "hour": clock.hour if clock else 0,
		"total_hours": clock.get_total_hours() if clock else 0,
	})
	while _history.size() > maxi(history_limit, 0):
		_history.pop_back()
	history_changed.emit()


# Spends an ability's resource costs from the Player as one transaction:
# checks every cost first, then takes them; if any part fails, everything
# already taken is restored exactly, so it either all succeeds or nothing
# changes. Returns true if spent (or there was nothing to spend).
func _spend_costs(d) -> bool:
	var costs: Dictionary = get_costs(d.id)
	var due := {}
	for r in costs:
		if costs[r] > 0.0:
			due[StringName(r)] = costs[r]
	if due.is_empty():
		return true
	var player := get_node_or_null(^"/root/Player")
	var state = player.get_state() if player else null
	if state == null:
		return false
	for r in due:
		if state.get_value(r) < due[r]:
			return false
	var reason: String = EXPOSURE_REASON % d.name
	var taken := {}   # resource -> value before
	for r in due:
		var before: float = state.get_value(r)
		var ok: bool
		match r:
			&"data": ok = state.try_spend_data(due[r], reason)
			&"compute": ok = state.try_consume_compute(due[r], reason)
			&"energy": ok = state.try_consume_energy(due[r], reason)
			_: ok = false
		if not ok:
			for t in taken:
				state.set_value(t, taken[t])   # roll back exactly
			return false
		taken[r] = before
	return true

func _upgrade_name(upgrade_id: String) -> String:
	var upgrades := get_node_or_null(^"/root/Upgrades")
	var u = upgrades.get_definition(upgrade_id) if upgrades else null
	return u.name if u and u.name != "" else upgrade_id


## "10" for whole numbers, "2.5" otherwise.
static func _num(v: float) -> String:
	return str(int(v)) if v == roundf(v) else str(v)
