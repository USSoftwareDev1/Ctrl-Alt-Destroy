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
## Timed modifiers from abilities: an active ability effect (Abilities,
## e.g. Resonance Burst) contributes its modifiers for as long as it lasts,
## combined by the same rule. Global ones count everywhere (get_value);
## country ones only for that country (get_value_for). Abilities calls
## refresh() whenever one starts or ends. They are not strengthened by the
## positive_effects boost (that boosts upgrades).

const PLAYER_STATE := preload("res://scripts/simulation/player_state.gd")
## Reason recorded when a new game removes every effect.
const RESET_REASON := "New game"

## Emitted after the active modifiers are recalculated.
signal modifiers_changed()

const CONFIG_PATH := "res://config/modifier_config.tres"

## Labels, drawbacks, inactive targets and the boost target (config/modifier_config.tres).
var config: Resource
## Current strength of beneficial effects from the boost target (1 = normal,
## 1.1 after +10% "Positive AI upgrade effects").
var boost: float = 1.0

var _by_target := {}   # target -> Array of {operation, value, source}
var _by_country := {}  # country id -> {target -> Array}: timed country modifiers
var _upgrades: Node
var _player: Node


func _ready() -> void:
	config = load(CONFIG_PATH) if ResourceLoader.exists(CONFIG_PATH) else load("res://scripts/simulation/modifier_config.gd").new()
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
	_by_target.clear()
	var boost_pct := 0.0
	if _upgrades:
		for id in _upgrades.get_owned_ids():
			for m in _upgrades.get_definition(id).modifiers:
				if String(m.get("target", "")) == _boost_target() and String(m.get("operation", "")) == "percent":
					boost_pct += float(m.get("value", 0.0)) * _upgrades.get_level(id)
	boost = maxf(0.0, 1.0 + boost_pct / 100.0)
	if _upgrades:
		for id in _upgrades.get_owned_ids():
			var level: int = _upgrades.get_level(id)
			for m in _upgrades.get_definition(id).modifiers:
				var t := String(m.get("target", ""))
				var op := String(m.get("operation", ""))
				var v := float(m.get("value", 0.0))
				if t != _boost_target():
					v = strengthen(t, op, v)
				add_modifier(t, op, v, id, level)
	_by_country.clear()
	var abilities := get_node_or_null(^"/root/Abilities")
	if abilities and abilities.has_method("get_timed_modifiers"):
		for m in abilities.get_timed_modifiers():
			if String(m.country) == "":
				add_modifier(m.target, m.operation, m.value, m.source)
			else:
				_add_country_modifier(String(m.country), m.target, m.operation, m.value, m.source)
	_apply_to_player(reason)
	modifiers_changed.emit()


func _boost_target() -> String:
	return config.boost_target if config else "positive_effects"


## True if this effect helps the player: it moves the target in the good
## direction (up, or down for targets in lower_is_better).
func is_beneficial(target: String, operation: String, value: float) -> bool:
	var up := value > 1.0 if operation == "multiply" else value > 0.0
	var down := value < 1.0 if operation == "multiply" else value < 0.0
	return down if (config and config.lower_is_better.has(target)) else up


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


## Display name of a target (config target_labels, or capitalised).
func get_label(target: String) -> String:
	return config.target_labels.get(target, target.capitalize()) if config else target.capitalize()


## False for targets no game system reads yet (config inactive_targets).
func is_active(target: String) -> bool:
	return not (config and config.inactive_targets.has(target))


## Adds one active modifier (counted `count` times). Used by refresh(); also
## handy for tests. Unknown operations are reported and ignored.
func add_modifier(target: String, operation: String, value: float, source: String = "", count: int = 1) -> void:
	if target.is_empty() or count < 1:
		return
	if operation not in ["add", "multiply", "percent", "unlock"]:
		push_error("Modifiers: unknown operation '%s' on '%s' (from '%s')" % [operation, target, source])
		return
	if is_nan(value) or is_inf(value) or (operation == "multiply" and value < 0.0):
		push_error("Modifiers: invalid value %s for '%s' on '%s' (from '%s')" % [value, operation, target, source])
		return
	if not _by_target.has(target):
		_by_target[target] = []
	_by_target[target].append({"operation": operation, "value": value, "source": source, "count": count})


# A timed modifier that applies to one country only.
func _add_country_modifier(country_id: String, target: String, operation: String, value: float, source: String) -> void:
	if target.is_empty() or operation not in ["add", "multiply", "percent"] or is_nan(value) or (operation == "multiply" and value < 0.0):
		push_error("Modifiers: invalid timed modifier %s %s on '%s' (from '%s')" % [operation, value, target, source])
		return
	var per: Dictionary = _by_country.get_or_add(country_id, {})
	if not per.has(target):
		per[target] = []
	per[target].append({"operation": operation, "value": value, "source": source, "count": 1})


## `base` combined with every active modifier for `target` that applies to
## one country: the global ones (as get_value) plus that country's own timed
## modifiers (e.g. from Collective Mind).
func get_value_for(target: String, country_id: String, base: float) -> float:
	var mods: Array = _by_target.get(target, []) + _by_country.get(country_id, {}).get(target, [])
	return combine(base, mods)


## A country's own timed modifiers for one target (copies).
func get_country_modifiers(country_id: String, target: String) -> Array:
	return _by_country.get(country_id, {}).get(target, []).map(func(m): return m.duplicate())


## Active modifiers for one target (copies), in the order they were added.
func get_modifiers(target: String) -> Array:
	return _by_target.get(target, []).map(func(m): return m.duplicate())


## Every target that has at least one active modifier.
func get_targets() -> PackedStringArray:
	return PackedStringArray(_by_target.keys())


## `base` combined with every active modifier for `target`
## (returns `base` unchanged if there are none).
func get_value(target: String, base: float) -> float:
	return combine(base, _by_target.get(target, []))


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
	return {"current": combine(base, _by_target.get(target, [])), "after": combine(base, mods)}


## The combination rule, on its own: (base + Σ add) × (1 + Σ percent / 100)
## × Π multiply, each modifier counted `count` times (default 1).
static func combine(base: float, modifiers: Array) -> float:
	var added := 0.0
	var percent := 0.0
	var factor := 1.0
	for m in modifiers:
		var n: int = m.get("count", 1)
		var v := float(m.get("value", 0.0))
		match String(m.get("operation", "")):
			"add":
				added += v * n
			"percent":
				percent += v * n
			"multiply":
				factor *= pow(v, n)
	var sum := base + added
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
