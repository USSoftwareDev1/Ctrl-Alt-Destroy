extends Node
## Universal modifier manager: combines the effects of every active upgrade.
##
## Registered as the autoload "Modifiers". Pure simulation code, no interface.
## It knows nothing about individual upgrades or stats. It collects the
## modifiers ({target, operation, value}) of every owned upgrade from the
## Upgrades global, and can combine them for any target name:
##
##   combined = (base + Σ add) × (1 + Σ percent / 100) × Π multiply
##
## so percentages from different upgrades add together (+10% and +15% make
## +25%, not +26.5%), and multipliers multiply. An upgrade owned at level L
## counts L times (add and percent × L, multiply to the power L). The order of
## upgrades never matters, and the result is always worked out from the base
## value, never from an already-modified one, so it can be recalculated any
## time with the same answer.
##
## Positive and negative modifiers: every operation works both ways, so an
## upgrade can give bonuses, penalties, or both.
##   add       +20 raises, −20 lowers
##   percent   +10 raises by 10%, −10 lowers by 10%
##   multiply  above 1 raises (×1.5), between 0 and 1 lowers (×0.8), 0 zeroes
## Bonuses and penalties on the same target simply combine (+15% and −5% make
## +10%). Percentages can't take a value below zero: the combined percent
## stops at −100%. A negative multiplier would flip the sign, so it is refused
## (reported and ignored). Player stats are also never negative, as always.
##
## Player stats: the player's resource limits (PlayerState.LIMITS, e.g.
## max_compute) are kept equal to their starting value from
## config/player_config.tres (start_<limit>) combined with the active
## modifiers. They are recalculated whenever an upgrade gains a level (bought
## instantly or finished researching; Upgrades.level_gained) or a new game
## clears the owned upgrades. Other targets (e.g. future rates) can be read with get_value(target, base) by whatever system owns them.
##
## Temporary modifiers (Phase 11): timed abilities register their modifiers
## with register_temporary() when their effect starts, with its duration in
## simulated hours (ability effects such as Resonance Burst, AI status effects
## such as Overheating, world events such as Market Panic). This engine counts
## every duration down by one on each sim tick and removes the modifiers
## automatically when it expires (temporary_expired), recalculating at once;
## an effect ended early (e.g. Memory Purge) unregisters its source itself. Global ones count everywhere (get_value); country ones only for
## that country (get_value_for). They are not strengthened by the
## positive_effects boost (that boosts upgrades).
##
## Limits (Phase 11): every value read from this engine is kept within its
## statistic's configurable min and max from the stat registry, the L and U
## in V = clamp((B + A)(1 + M)Q, L, U), so no combination of upgrades,
## abilities and world events can push a stat out of range (get_value,
## get_value_for, preview, and the player's resource limits). The
## positive_effects boost is limited the same way.
##
## Conditional modifiers (Phase 11): any flat, percentage or multiplier
## registration can carry a condition on one of the player's resources (see
## ModifierCondition, e.g. {"resource": "exposure", "at_least": 50}). It
## counts only while the condition holds. Whenever a resource changes, the
## conditions watching it are checked; when one crosses its threshold the
## engine recalculates at once (reason "Condition met: …" / "Condition ended:
## …") and announces it (condition_changed).
##
## Registration (Phase 11): a system registers its modifiers with this engine
## against named statistics from the stat registry, by source (e.g. an
## upgrade's id), instead of the engine reading that system's data. A
## registration aimed at a stat that isn't registered is refused. Today:
##   flat numerical modifiers (register_flat: the A in (B + A)(1 + M)Q, data
##   operation "add") and additive percentage modifiers (register_percent:
##   the M, data operation "percent"; percentages from every source add
##   together, +10% and +15% make +25%) and special multiplicative modifiers
##   (register_multiplier: the Q, data operation "multiply"; multipliers
##   multiply each other, ×1.5 and ×2 make ×3, so they are meant for rare,
##   special late-game effects, not ordinary upgrades), all registered by
##   Upgrades for every owned upgrade.
## Registered values are combined like any other modifier (so beneficial
## upgrade bonuses are still strengthened by positive_effects, whose own
## percentage is itself registered).

## Phase 20: the fields a saved game stores (see SaveManager).
const SAVE_FIELDS := ["_registered"]

const PLAYER_STATE := preload("res://scripts/simulation/player_state.gd")
const STAT_REGISTRY := preload("res://scripts/simulation/stat_registry.gd")
const MODIFIER_CONDITION := preload("res://scripts/simulation/modifier_condition.gd")
## Reason recorded when a new game removes every effect.
const RESET_REASON := "New game"

## Emitted after the active modifiers are recalculated.
signal modifiers_changed()
## Emitted when a source's temporary modifiers expire (their duration ran out).
signal temporary_expired(source: String)
## Emitted when a conditional modifier switches on (active) or off because a
## resource crossed its threshold.
signal condition_changed(source: String, stat: String, active: bool)

## Reason recorded when temporary modifiers expire and stats change back.
const EXPIRED_REASON := "Temporary effect expired"

const CONFIG_PATH := "res://config/modifier_config.tres"
## Kind of a flat numerical modifier (combined as operation "add").
const FLAT := "flat"
## Kind of an additive percentage modifier (combined as operation "percent").
const PERCENT := "percent"
## Kind of a special multiplicative modifier (combined as operation "multiply").
const MULTIPLIER := "multiplier"
## Kind of a bonus scale (combined as operation "bonus_scale"): multiplies only
## the positive percentage bonuses of a stat, never its base or penalties
## (an anti-synergy can weaken a combined bonus without touching the base).
const BONUS_SCALE := "bonus_scale"
## The modifier operation each registered kind combines as.
const KIND_OPERATIONS := {FLAT: "add", PERCENT: "percent", MULTIPLIER: "multiply", BONUS_SCALE: "bonus_scale"}

## Drawbacks and the boost target (config/modifier_config.tres).
var config: Resource
## The centralized registry of modifiable gameplay statistics
## (data/rules/stat_registry.json): every modifier target, its name and
## whether a system reads it yet.
var registry: RefCounted
## Current strength of beneficial effects from the boost target (1 = normal,
## 1.1 after +10% "Positive AI upgrade effects").
var boost: float = 1.0

var _by_target := {}   # target -> Array of {operation, value, source}
var _by_country := {}  # country id -> {target -> Array}: timed country modifiers
var _registered := {}  # source -> Array of {"stat", "kind", "value", "count", "condition", …}
# Stacking group -> {"min", "max"} on the group's combined multiplier.
var _stacking_limits := {}
var _cond_state := {}  # "source|index" -> condition met at the last refresh
var _in_refresh := false
var _recheck := false  # a resource changed during a refresh: check conditions again after it
var _cond_depth := 0   # guards against conditions flipping each other forever
var _upgrades: Node
var _player: Node


func _ready() -> void:
	config = load(CONFIG_PATH) if ResourceLoader.exists(CONFIG_PATH) else load("res://scripts/simulation/modifier_config.gd").new()
	registry = STAT_REGISTRY.load_file()
	for p in registry.get_problems():
		push_error("Modifiers: stat registry: " + p)
	# Once every system has loaded its data: report modifiers aimed at stats
	# the registry doesn't know.
	_report_registry.call_deferred()
	_upgrades = get_node_or_null(^"/root/Upgrades")
	_player = get_node_or_null(^"/root/Player")
	if _upgrades == null:
		push_error("Modifiers: Upgrades not found; no upgrade effects")
		return
	# Abilities is created after this node; it calls refresh() itself when
	# its timed effects change.
	_upgrades.level_gained.connect(func(_id, _level, reason): refresh(reason))
	_upgrades.level_lost.connect(func(_id, _level, reason): refresh(reason))
	_upgrades.owned_reset.connect(func(): refresh(RESET_REASON))
	if _player and _player.has_signal("resource_changed"):
		_player.resource_changed.connect(_on_resource_changed)
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): expire_temporary())
	# Recalculated whenever an upgrade is purchased (level_gained), removed
	# (level_lost, owned_reset) or disabled / enabled (disabled_changed).
	if _upgrades.has_signal("disabled_changed"):
		_upgrades.disabled_changed.connect(func(_id, _off, reason): refresh(reason))
	_upgrades.upgrades_loaded.connect(func(_n): refresh(RESET_REASON))
	refresh(RESET_REASON)


## Re-collects the modifiers of every owned upgrade and updates the player's
## stats to match. `reason` is recorded in the resource history for any stat
## that changes.
##
## The boost target (positive_effects) is collected first: its percent makes
## every beneficial effect of the other upgrades that much stronger (see
## strengthen()); drawbacks are not strengthened.
func refresh(reason: String = "") -> void:
	_in_refresh = true
	_by_target.clear()
	_by_country.clear()
	_cond_state.clear()
	var state = _player.get_state() if _player else null
	# The boost (positive_effects) comes from registered percentages.
	var boost_pct := 0.0
	for source in _registered:
		for r in _registered[source]:
			if r.kind == PERCENT and r.stat == _boost_target() and MODIFIER_CONDITION.is_met(r.condition, state):
				boost_pct += r.value * r.count
	boost_pct = limit(_boost_target(), boost_pct)
	boost = maxf(0.0, 1.0 + boost_pct / 100.0)
	opposition_amplification = _opposition_amplification(state)
	if _upgrades:
		for id in (_upgrades.get_active_ids() if _upgrades.has_method("get_active_ids") else _upgrades.get_owned_ids()):
			var level: int = _upgrades.get_level(id)
			for m in _upgrades.get_definition(id).modifiers:
				var t := String(m.get("target", ""))
				var op := String(m.get("operation", ""))
				var v := float(m.get("value", 0.0))
				if op in ["add", "percent", "multiply"]:
					continue   # registered by Upgrades instead (register_flat / _percent / _multiplier)
				if t != _boost_target():
					v = strengthen(t, op, v)
				add_modifier(t, op, v, id, level)
	# Registered modifiers (Phase 11), in registration order.
	for source in _registered:
		var list: Array = _registered[source]
		for i in list.size():
			var r: Dictionary = list[i]
			if not r.condition.is_empty():
				var met := MODIFIER_CONDITION.is_met(r.condition, state)
				_cond_state["%s|%d" % [source, i]] = met
				if not met:
					continue   # conditional modifier, condition not met: doesn't count
			var op: String = KIND_OPERATIONS[r.kind]
			var rv: float = r.value
			if r.boostable and r.stat != _boost_target():
				rv = strengthen(r.stat, op, r.value)
			rv = amplify(source, r.kind, r.stat, rv)
			if r.country == "":
				add_modifier(r.stat, op, rv, source, r.count, r.get("group", ""))
			else:
				_add_country_modifier(r.country, r.stat, op, rv, source, r.get("group", ""))
	_apply_to_player(reason)
	_in_refresh = false
	modifiers_changed.emit()
	if _recheck:
		_recheck = false
		_check_conditions("")


# A resource changed (Player.resource_changed): check the conditions that
# watch it.
func _on_resource_changed(resource: StringName, _old: float, _new: float, _reason: String) -> void:
	if _in_refresh:
		_recheck = true   # e.g. a limit changed during this refresh
		return
	_check_conditions(String(resource))


# Recalculates if any conditional modifier (watching `resource`, or any if "")
# has crossed its threshold since the last refresh, and announces each switch.
func _check_conditions(resource: String) -> void:
	var flips := get_condition_flips(resource)
	if flips.is_empty() or _cond_depth > 3:
		return
	_cond_depth += 1
	var f: Dictionary = flips[0]
	refresh(("Condition met: %s" if f.active else "Condition ended: %s") % MODIFIER_CONDITION.describe(f.condition).trim_prefix("while "))
	for x in flips:
		condition_changed.emit(x.source, x.stat, x.active)
	_cond_depth -= 1


## Conditional modifiers whose condition (on `resource`, or any if "") has
## changed since the last recalculation: [{"source", "stat", "active",
## "condition"}].
func get_condition_flips(resource: String = "") -> Array:
	var out := []
	var state = _player.get_state() if _player else null
	for source in _registered:
		var list: Array = _registered[source]
		for i in list.size():
			var c: Dictionary = list[i].condition
			if c.is_empty() or (resource != "" and not MODIFIER_CONDITION.watched(c).has(resource)):
				continue
			var met := MODIFIER_CONDITION.is_met(c, state)
			if met != _cond_state.get("%s|%d" % [source, i], false):
				out.append({"source": source, "stat": list[i].stat, "active": met, "condition": c})
	return out


func _boost_target() -> String:
	return config.boost_target if config else "positive_effects"


## True if this effect helps the player: it moves the target in the good
## direction (up, or down for targets in lower_is_better).
func is_beneficial(target: String, operation: String, value: float) -> bool:
	var up := value > 1.0 if operation == "multiply" else value > 0.0
	var down := value < 1.0 if operation == "multiply" else value < 0.0
	return down if (config and config.lower_is_better.has(target)) else up


## Opposition technology amplification (Emergency Mobilization): the factor
## by which every ordinary (additive percentage) modifier from an opposition
## technology (source "opposition:<id>") counts now: 1 + the
## "opposition_tech_amplification" statistic / 100 (×1 normally, ×1.25 during
## Emergency Mobilization). Recomputed from the registered (original) values
## at every refresh and never written back, so it can't accumulate; it never
## applies to its own statistic, flat values or special multipliers.
var opposition_amplification: float = 1.0
const OPPOSITION_TECH_PREFIX := "opposition:"
const AMPLIFICATION_TARGET := "opposition_tech_amplification"


func _opposition_amplification(state) -> float:
	var pct := 0.0
	for source in _registered:
		for r in _registered[source]:
			if r.stat == AMPLIFICATION_TARGET and r.kind == FLAT and MODIFIER_CONDITION.is_met(r.condition, state):
				pct += r.value * r.count
	return maxf(0.0, 1.0 + limit(AMPLIFICATION_TARGET, pct) / 100.0)


## A registered modifier's value with opposition technology amplification
## applied: only percentage modifiers from opposition technologies (never the
## amplification statistic itself); computed from the given original value.
func amplify(source: String, kind: String, stat: String, value: float) -> float:
	if kind != PERCENT or stat == AMPLIFICATION_TARGET or not source.begins_with(OPPOSITION_TECH_PREFIX) or is_equal_approx(opposition_amplification, 1.0):
		return value
	return value * opposition_amplification


## The value with the current boost applied if the effect is beneficial
## (add/percent × boost; multiply 1 + (v − 1) × boost); unchanged otherwise.
func strengthen(target: String, operation: String, value: float) -> float:
	if operation == "unlock" or is_equal_approx(boost, 1.0) or not is_beneficial(target, operation, value):
		return value
	return 1.0 + (value - 1.0) * boost if operation == "multiply" else value * boost


## True if an owned upgrade unlocks this target (an "unlock" modifier), e.g.
## an ability. Unlocks don't change any number; the system that owns the
## target checks this.
func is_unlocked(target: String) -> bool:
	return _by_target.get(target, []).any(func(m): return m.operation == "unlock")


## Display name of a target: its name in the stat registry, or the target
## capitalised if it isn't registered.
func get_label(target: String) -> String:
	var n: String = registry.get_stat_name(target) if registry else ""
	return n if n != "" else target.capitalize()


## False for registered stats no game system reads yet (stat registry
## read_by "not read yet"); true otherwise.
func is_active(target: String) -> bool:
	return registry == null or not registry.has_stat(target) or registry.is_read(target)


## Every modifier target used anywhere in the game's data, with where it is
## used: [{"target", "source"}] (source e.g. "upgrade neural_expansion",
## "ability overclock", "AI status effect overheating", "world event
## market_panic", "world meter strategic_crisis"). Read from the systems that
## own the data, through their public functions.
func get_used_targets() -> Array:
	var out := []
	if _upgrades:
		for id in _upgrades.get_ids():
			for m in _upgrades.get_definition(id).modifiers:
				out.append({"target": String(m.get("target", "")), "source": "upgrade " + id})
	var abilities := get_node_or_null(^"/root/Abilities")
	if abilities:
		for id in abilities.get_ids():
			for m in abilities.get_definition(id).modifiers:
				out.append({"target": m.target, "source": "ability " + id})
		for id in abilities.get_ai_status_ids():
			for m in abilities.get_ai_status_definition(id).modifiers:
				out.append({"target": m.target, "source": "AI status effect " + id})
		for id in abilities.get_world_event_ids():
			for m in abilities.get_world_event_definition(id).modifiers:
				out.append({"target": m.target, "source": "world event " + id})
	var syn := get_node_or_null(^"/root/Synergies")
	if syn:
		for id in syn.get_ids():
			for m in syn.get_definition(id).modifiers:
				out.append({"target": m.target, "source": "synergy " + id})
	var opp := get_node_or_null(^"/root/Opposition")
	if opp and opp.has_method("get_upgrade_ids"):
		for id in opp.get_upgrade_ids():
			for m in opp.get_upgrade_definition(id).modifiers:
				out.append({"target": String(m.get("target", "")), "source": "opposition upgrade " + id})
	var anti := get_node_or_null(^"/root/AntiSynergies")
	if anti:
		for id in anti.get_ids():
			for m in anti.get_definition(id).modifiers:
				out.append({"target": m.target, "source": "conflict " + id})
	var world := get_node_or_null(^"/root/WorldState")
	if world and world.has_method("get_meter_ids"):
		for id in world.get_meter_ids():
			var def: Dictionary = world.get_meter_definition(id)
			for k in def.per_point:
				out.append({"target": String(k), "source": "world meter " + id})
			if def.growth_target != "":
				out.append({"target": def.growth_target, "source": "world meter " + id})
	if world and world.has_method("get_crisis_stages"):
		for st in world.get_crisis_stages():
			for m in st.modifiers + st.share_modifiers:
				out.append({"target": String(m.get("target", "")), "source": "crisis stage " + st.id})
	if world and world.has_method("get_recovery_modifier_list"):
		for m in world.get_recovery_modifier_list():
			out.append({"target": String(m.target), "source": "regional recovery"})
	var evm := get_node_or_null(^"/root/EventManager")
	if evm and evm.has_method("get_effect_targets"):
		for t in evm.get_effect_targets():
			out.append({"target": t, "source": "random event"})
	var si := get_node_or_null(^"/root/StatusInteractions")
	if si:
		for eid in si.get_effect_ids():
			if si.get_effect_target(eid) != "":
				out.append({"target": si.get_effect_target(eid), "source": "status effect " + eid})
	return out


## Modifier targets used in the data that the stat registry doesn't list:
## [{"target", "source"}], one per use. Empty when everything is registered.
func find_unregistered_targets() -> Array:
	if registry == null:
		return []
	return get_used_targets().filter(func(u): return not registry.has_stat(u.target))


func _report_registry() -> void:
	var missing := find_unregistered_targets()
	print("Modifiers: stat registry lists %d modifiable statistics%s" % [registry.get_count(),
		"" if missing.is_empty() else "; %d modifier(s) aim at unregistered stats" % missing.size()])
	for u in missing:
		push_warning("Modifiers: '%s' (%s) isn't in the stat registry (%s)" % [u.target, u.source, STAT_REGISTRY.PATH])


## Registers a flat numerical modifier: `value` added to the named statistic
## (the A in (B + A)(1 + M)Q), counted `count` times (e.g. an upgrade's level),
## on behalf of `source` (any unique name; upgrades use their id). The stat
## must be in the stat registry; otherwise, or for an invalid value or count,
## nothing is registered and false is returned. Takes effect at the next
## refresh() (the source's own signal usually triggers it, e.g.
## Upgrades.level_gained).
## `condition` (optional, see ModifierCondition): the modifier counts only
## while it holds, e.g. {"resource": "exposure", "at_least": 50}.
## `boostable` false: not strengthened by the positive_effects boost (e.g.
## synergies, whose strength is fixed).
func register_flat(source: String, stat: String, value: float, count: int = 1, condition: Dictionary = {}, boostable := true) -> bool:
	return _register(source, stat, FLAT, value, count, "", boostable, false, condition)


## Registers an additive percentage modifier: `value` percent (+10 = +10%,
## −15 = −15%) on the named statistic (the M in (B + A)(1 + M)Q), counted
## `count` times. Percentages on a stat from every source add together
## (+10% and +15% make +25%, not +26.5%); the total can't go below −100%.
## Same rules as register_flat: the stat must be registered, refused
## otherwise; takes effect at the next refresh().
func register_percent(source: String, stat: String, value: float, count: int = 1, condition: Dictionary = {}, boostable := true) -> bool:
	return _register(source, stat, PERCENT, value, count, "", boostable, false, condition)


## Registers a special multiplicative modifier: the named statistic is
## multiplied by `factor` (the Q in (B + A)(1 + M)Q), counted `count` times
## (factor to the power count). Multipliers multiply each other (×1.5 and ×2
## make ×3), so a few of them grow very fast: keep them for special,
## late-game effects and use percentages for ordinary bonuses. ×0 zeroes the
## stat; a negative factor would flip its sign, so it is refused. Same rules as
## register_flat otherwise.
## Registers a bonus scale: the named statistic's positive percentage bonuses
## (their sum) are multiplied by `factor` (0.75 = the combined bonus reduced by
## 25%); its base value, flat modifiers and percentage penalties are not
## touched. Several scales multiply. Never strengthened by the boost.
func register_bonus_scale(source: String, stat: String, factor: float, condition: Dictionary = {}) -> bool:
	if factor < 0.0:
		push_error("Modifiers: '%s' can't register a negative bonus scale on '%s'" % [source, stat])
		return false
	return _register(source, stat, BONUS_SCALE, factor, 1, "", false, false, condition)


func register_multiplier(source: String, stat: String, factor: float, count: int = 1, condition: Dictionary = {}, boostable := true) -> bool:
	if factor < 0.0:
		push_error("Modifiers: '%s' can't register a negative multiplier (×%s) on '%s'" % [source, factor, stat])
		return false
	return _register(source, stat, MULTIPLIER, factor, count, "", boostable, false, condition)


## Registers a temporary modifier for a timed effect (an ability's effect,
## an AI status effect, a world event): `operation` "add", "percent" or
## "multiply" (the flat, percentage or multiplier kind) with `value` on the
## named statistic, for everywhere (`country_id` "") or only one country. It
## lasts until the timed effect unregisters its source (unregister_source)
## when it ends; it is not strengthened by the positive_effects boost. Same
## validation as the other kinds. Takes effect at the next refresh().
##
## `group` (optional) puts the modifier in a stacking group (e.g. "status"):
## the multipliers of one group on one statistic (and country) are multiplied
## together and the result is kept within that group's stacking limit
## (set_stacking_limit) before it combines with every other modifier. The
## limit never touches modifiers outside the group.
func register_temporary(source: String, stat: String, operation: String, value: float, country_id: String = "", hours: int = 0, group: String = "") -> bool:
	var kind := ""
	for k in KIND_OPERATIONS:
		if KIND_OPERATIONS[k] == operation:
			kind = k
	if kind == "":
		push_error("Modifiers: '%s': unknown temporary operation '%s' on '%s'" % [source, operation, stat])
		return false
	if kind == MULTIPLIER and value < 0.0:
		push_error("Modifiers: '%s' can't register a negative multiplier (×%s) on '%s'" % [source, value, stat])
		return false
	if not _register(source, stat, kind, value, 1, country_id, false, true):
		return false
	_registered[source].back()["hours_left"] = maxi(0, hours)
	_registered[source].back()["group"] = group
	return true


# ---- stacking groups -------------------------------------------------------
# Related modifiers can share a stacking group with a configurable limit on
# their combined multiplier (e.g. the regional statuses: 0.5–2.0, set by
# StatusInteractions from data/rules/status_interactions.json). Each modifier
# keeps its own source; only the group's combined multiplier is limited.

## Sets (or replaces) a group's limit on its combined multiplier. Takes effect
## at the next refresh().
func set_stacking_limit(group: String, min_factor: float, max_factor: float) -> void:
	if group == "" or is_nan(min_factor) or is_nan(max_factor):
		return
	_stacking_limits[group] = {"min": minf(min_factor, max_factor), "max": maxf(min_factor, max_factor)}


## A group's limit {"min", "max"}, or {} if it has none.
func get_stacking_limit(group: String) -> Dictionary:
	return _stacking_limits.get(group, {}).duplicate()


## The combined multiplier of one group on one statistic, as it applies in one
## country (country "" = only the world-wide ones): {"group", "stat",
## "country", "raw" (product before the limit), "clamped" (after it), "min",
## "max", "sources": [{source, value}]}, or {} if the group has nothing there.
func get_group_combination(group: String, stat: String, country_id: String = "") -> Dictionary:
	var mods: Array = _by_target.get(stat, []) + (_by_country.get(country_id, {}).get(stat, []) if country_id != "" else [])
	var raw := 1.0
	var sources := []
	for m in mods:
		if m.get("group", "") == group and m.operation == "multiply":
			raw *= pow(m.value, m.count)
			sources.append({"source": m.source, "value": m.value})
	if sources.is_empty():
		return {}
	var lim: Dictionary = _stacking_limits.get(group, {})
	return {"group": group, "stat": stat, "country": country_id, "raw": raw,
		"clamped": clampf(raw, lim.min, lim.max) if not lim.is_empty() else raw,
		"min": lim.get("min"), "max": lim.get("max"), "sources": sources}


## Every group combination now in force, for the inspector: one per (group,
## statistic, country) that has grouped modifiers.
func get_group_combinations() -> Array:
	var keys := {}
	for t in _by_target:
		for m in _by_target[t]:
			if m.get("group", "") != "":
				keys["%s|%s|" % [m.group, t]] = [m.group, t, ""]
	for c in _by_country:
		for t in _by_country[c]:
			for m in _by_country[c][t]:
				if m.get("group", "") != "":
					keys["%s|%s|%s" % [m.group, t, c]] = [m.group, t, c]
	var out := []
	for k in keys:
		var g: Dictionary = get_group_combination(keys[k][0], keys[k][1], keys[k][2])
		if not g.is_empty():
			out.append(g)
	return out


## Counts every temporary modifier with a duration down by one simulated hour
## and removes the ones whose duration has run out, then recalculates and
## announces each expired source (temporary_expired). Called on every sim
## tick, after the hour's effects have used the modifiers (so a 12-hour effect
## counts for exactly 12 ticks). Temporary modifiers registered with hours 0
## last until unregistered.
func expire_temporary() -> void:
	var expired := PackedStringArray()
	for source in _registered.keys():
		var keep := []
		for r in _registered[source]:
			if r.temporary and r.get("hours_left", 0) > 0:
				r.hours_left -= 1
				if r.hours_left <= 0:
					if not expired.has(source):
						expired.append(source)
					continue
			keep.append(r)
		if keep.is_empty():
			_registered.erase(source)
		else:
			_registered[source] = keep
	if expired.is_empty():
		return
	refresh(EXPIRED_REASON)
	for s in expired:
		temporary_expired.emit(s)


func _register(source: String, stat: String, kind: String, value: float, count: int, country_id: String = "", boostable := true, temporary := false, condition: Dictionary = {}) -> bool:
	var cond_problems := MODIFIER_CONDITION.validate(condition)
	if not cond_problems.is_empty():
		push_error("Modifiers: '%s' can't register a modifier on '%s': %s" % [source, stat, "; ".join(cond_problems)])
		return false
	if registry and not registry.has_stat(stat):
		push_error("Modifiers: '%s' can't register a %s modifier on '%s': not in the stat registry" % [source, kind, stat])
		return false
	if source.is_empty() or count < 1 or is_nan(value) or is_inf(value):
		push_error("Modifiers: invalid %s modifier %s ×%d on '%s' from '%s'" % [kind, value, count, stat, source])
		return false
	if not _registered.has(source):
		_registered[source] = []
	_registered[source].append({"stat": stat, "kind": kind, "value": value, "count": count, "country": country_id, "boostable": boostable, "temporary": temporary, "condition": condition.duplicate()})
	return true


## Removes everything `source` registered (takes effect at the next refresh()).
func unregister_source(source: String) -> void:
	_registered.erase(source)


## What a source has registered (copies; every source's if `source` is "").
func get_registered(source: String = "") -> Array:
	var out := []
	for s in _registered:
		if source == "" or s == source:
			for r in _registered[s]:
				var c := {"stat": r.stat, "kind": r.kind, "value": r.value, "count": r.count, "source": s}
				if not r.condition.is_empty():
					c["condition"] = r.condition.duplicate()
					c["active"] = MODIFIER_CONDITION.is_met(r.condition, _player.get_state() if _player else null)
				if r.temporary:
					c["temporary"] = true
					c["country"] = r.country
					c["hours_left"] = r.get("hours_left", 0)
				out.append(c)
	return out


## Everything currently registered with the engine, for inspection (the debug
## modifier inspector): one entry per statistic that has at least one
## modifier, in stat registry order (unregistered names last):
##   {"stat", "name", "min", "max", "add" (Σ flat), "percent" (Σ %), "factor"
##    (Π multipliers), "unlocked", "modifiers": [...]}
## each modifier {"source", "kind" (flat / percent / multiplier / unlock),
## "value" (as it counts now, after the positive_effects boost), "count",
## "country" ("" = everywhere), "temporary", "hours_left" (0 = no duration),
## "condition" ({} = none), "active" (false only for a conditional modifier
## whose condition isn't met; those don't count in the sums)}.
func get_inspection() -> Array:
	var by_stat := {}
	var state = _player.get_state() if _player else null
	for source in _registered:
		for r in _registered[source]:
			var op: String = KIND_OPERATIONS[r.kind]
			var v: float = r.value
			if r.boostable and r.stat != _boost_target():
				v = strengthen(r.stat, op, r.value)
			var amp := amplify(source, r.kind, r.stat, 1.0) if r.kind == PERCENT else 1.0
			v = amplify(source, r.kind, r.stat, v)
			var on := MODIFIER_CONDITION.is_met(r.condition, state)
			by_stat.get_or_add(r.stat, []).append({"source": source, "kind": r.kind, "value": v, "count": r.count, "amplified": amp,
				"country": r.country, "temporary": r.temporary, "hours_left": r.get("hours_left", 0),
				"condition": r.condition.duplicate(), "active": on, "group": r.get("group", "")})
	for t in _by_target:
		for m in _by_target[t]:
			if m.operation == "unlock":
				by_stat.get_or_add(t, []).append({"source": m.source, "kind": "unlock", "value": m.value, "count": m.count,
					"country": "", "temporary": false, "hours_left": 0, "condition": {}, "active": true})
	var order: Array = Array(registry.get_ids()) if registry else []
	for t in by_stat:
		if not order.has(t):
			order.append(t)
	var out := []
	for t in order:
		if not by_stat.has(t):
			continue
		var add := 0.0
		var pct := 0.0
		var factor := 1.0
		for m in by_stat[t]:
			if not m.active or m.country != "":
				continue   # sums are the global ones; per-country modifiers are listed with their country
			match m.kind:
				FLAT: add += m.value * m.count
				PERCENT: pct += m.value * m.count
				MULTIPLIER: factor *= pow(m.value, m.count)
				BONUS_SCALE: factor = factor   # shown on its own row; applies to the bonuses only
		out.append({"stat": t, "name": get_label(t), "min": registry.get_min(t) if registry else null, "max": registry.get_max(t) if registry else null,
			"add": add, "percent": pct, "factor": factor, "unlocked": is_unlocked(t), "modifiers": by_stat[t]})
	return out


## Adds one active modifier (counted `count` times). Used by refresh(); also
## handy for tests. Unknown operations are reported and ignored.
func add_modifier(target: String, operation: String, value: float, source: String = "", count: int = 1, group: String = "") -> void:
	if target.is_empty() or count < 1:
		return
	if operation not in ["add", "multiply", "percent", "unlock", "bonus_scale"]:
		push_error("Modifiers: unknown operation '%s' on '%s' (from '%s')" % [operation, target, source])
		return
	if is_nan(value) or is_inf(value) or (operation == "multiply" and value < 0.0):
		push_error("Modifiers: invalid value %s for '%s' on '%s' (from '%s')" % [value, operation, target, source])
		return
	if not _by_target.has(target):
		_by_target[target] = []
	_by_target[target].append(_with_group({"operation": operation, "value": value, "source": source, "count": count}, group))


# A timed modifier that applies to one country only.
func _add_country_modifier(country_id: String, target: String, operation: String, value: float, source: String, group: String = "") -> void:
	if target.is_empty() or operation not in ["add", "multiply", "percent", "bonus_scale"] or is_nan(value) or (operation in ["multiply", "bonus_scale"] and value < 0.0):
		push_error("Modifiers: invalid timed modifier %s %s on '%s' (from '%s')" % [operation, value, target, source])
		return
	var per: Dictionary = _by_country.get_or_add(country_id, {})
	if not per.has(target):
		per[target] = []
	per[target].append(_with_group({"operation": operation, "value": value, "source": source, "count": 1}, group))


# Tags a modifier with its stacking group and that group's limit (so the
# static combine() can apply it).
func _with_group(m: Dictionary, group: String) -> Dictionary:
	if group != "":
		m["group"] = group
		var lim: Dictionary = _stacking_limits.get(group, {})
		if not lim.is_empty():
			m["group_min"] = lim.min
			m["group_max"] = lim.max
	return m


## `base` combined with every active modifier for `target` that applies to
## one country: the global ones (as get_value) plus that country's own timed
## modifiers (e.g. from Collective Mind).
func get_value_for(target: String, country_id: String, base: float) -> float:
	var mods: Array = _by_target.get(target, []) + _by_country.get(country_id, {}).get(target, [])
	return limit(target, combine(base, mods))


## A country's own timed modifiers for one target (copies).
func get_country_modifiers(country_id: String, target: String) -> Array:
	return _by_country.get(country_id, {}).get(target, []).map(func(m): return m.duplicate())


## Active modifiers for one target (copies), in the order they were added.
func get_modifiers(target: String) -> Array:
	return _by_target.get(target, []).map(func(m): return m.duplicate())


## Every target that has at least one active modifier.
func get_targets() -> PackedStringArray:
	return PackedStringArray(_by_target.keys())


## `base` combined with every active modifier for `target`, then kept within
## the statistic's min and max (see limit()): V = clamp((B + A)(1 + M)Q, L, U).
## Returns `base` (within limits) if there are no modifiers.
func get_value(target: String, base: float) -> float:
	return limit(target, combine(base, _by_target.get(target, [])))


## `value` kept within the statistic's configurable min and max (stat
## registry); unchanged for stats without limits or not registered.
func limit(target: String, value: float) -> float:
	return registry.clamp_value(target, value) if registry else value


## The base value of a target this manager knows how to apply (a player
## resource limit: its start_<limit> value in config/player_config.tres), or
## null for any other target.
func get_base(target: String) -> Variant:
	if not PLAYER_STATE.LIMITS.has(StringName(target)):
		# other systems can own a base too (e.g. Upgrades: refund_percent)
		return _upgrades.get_effect_base(target) if _upgrades and _upgrades.has_method("get_effect_base") else null
	var config: Resource = PLAYER_STATE.load_config()
	var base_name := "start_" + target
	return float(config.get(base_name)) if base_name in config else null


## What a target would become if `extra` modifiers ({operation, value} each)
## were added to the active ones: {"current": value now, "after": value then},
## both combined from the base. Empty if the target's base isn't known
## (see get_base). Changes nothing.
func preview(target: String, extra: Array) -> Dictionary:
	var base = get_base(target)
	if base == null:
		return {}
	var mods: Array = _by_target.get(target, []).duplicate()
	for m in extra:
		if String(m.get("operation", "")) in ["add", "multiply", "percent"]:
			mods.append({"operation": m.operation, "value": strengthen(target, m.operation, float(m.get("value", 0.0))), "count": int(m.get("count", 1))})
	return {"current": limit(target, combine(base, _by_target.get(target, []))), "after": limit(target, combine(base, mods))}


## The combination rule, on its own: (base + Σ add) × (1 + Σ percent / 100)
## × Π multiply, each modifier counted `count` times (default 1). Bonus
## scales (operation "bonus_scale") multiply only the positive percentages
## before they are added: percent = Σ penalties + Σ bonuses × Π scales.
static func combine(base: float, modifiers: Array) -> float:
	var added := 0.0
	var percent := 0.0
	var bonus_pct := 0.0
	var bonus_scale := 1.0
	var factor := 1.0
	var groups := {}   # stacking group -> [product, min or null, max or null]
	for m in modifiers:
		var n: int = m.get("count", 1)
		var v := float(m.get("value", 0.0))
		match String(m.get("operation", "")):
			"add":
				added += v * n
			"percent":
				if v > 0.0:
					bonus_pct += v * n
				else:
					percent += v * n
			"multiply":
				var g := String(m.get("group", ""))
				if g == "":
					factor *= pow(v, n)
				else:
					var e: Array = groups.get_or_add(g, [1.0, m.get("group_min"), m.get("group_max")])
					e[0] *= pow(v, n)
			"bonus_scale":
				bonus_scale *= pow(v, n)
	for g in groups:
		var e: Array = groups[g]
		factor *= clampf(e[0], e[1], e[2]) if e[1] != null and e[2] != null else e[0]
	var sum := base + added
	percent += bonus_pct * bonus_scale
	# penalties can remove at most 100%
	percent = maxf(percent, -100.0)
	# sum + sum × percent / 100 rather than sum × (1 + percent/100), so
	# 100 + 10% is exactly 110 (not 110.00000000000001)
	return (sum + sum * percent / 100.0) * factor


## True if the modifier lowers its target (add or percent below 0, multiply
## below 1); false for bonuses and for modifiers that change nothing.
static func is_penalty(modifier: Dictionary) -> bool:
	var v := float(modifier.get("value", 0.0))
	return v < 1.0 if String(modifier.get("operation", "")) == "multiply" else v < 0.0


# Sets each player resource limit to its starting value combined with the
# active modifiers.
func _apply_to_player(reason: String) -> void:
	if _player == null or _player.get_state() == null:
		return
	var state = _player.get_state()
	var config: Resource = PLAYER_STATE.load_config()
	for stat in PLAYER_STATE.LIMITS:
		var base_name := "start_" + String(stat)
		if not base_name in config:
			push_error("Modifiers: player config has no '%s'" % base_name)
			continue
		var value := get_value(String(stat), float(config.get(base_name)))
		if state.get_value(stat) != value:
			state.set_value(stat, value, reason)


## Phase 20: after a saved game is loaded: every restored modifier takes effect.
func _after_load() -> void:
	refresh("Saved game loaded")
