extends Node
## Upgrade manager: loads every upgrade definition from a data file and keeps
## them for the rest of the game.
##
## Registered as the autoload "Upgrades". Pure simulation code, no interface.
## The data file (data/upgrades/upgrades.json by default, set in
## config/upgrade_config.tres) holds {"upgrades": [ {...}, {...} ]}; each entry
## becomes an UpgradeDefinition. Every upgrade is handled the same way: there
## is no code for individual upgrades.
##
## Loading checks the whole set and reports problems (to the Output panel and
## get_load_problems()):
##   - entries that aren't objects, have no id, or repeat an id are skipped;
##   - each definition's own checks (UpgradeDefinition.validate());
##   - prerequisites or exclusions naming upgrades that don't exist;
## Prerequisites: every entry must be met (ALL); an entry "a|b|c" is met by
## owning any one of a, b or c (ANY). See prerequisite_options().
##   - prerequisite loops (A needs B, B needs A), which could never be bought.
## Upgrades with only these later problems are still loaded, so a typo in one
## entry never hides the rest.
##
## Buying: purchase(id) works the same for every upgrade. It spends the
## upgrade's cost in Data (through the Player's PlayerState, so the resource
## history records "Purchased <name>"), raises the upgrade's level and
## announces upgrade_purchased. It doesn't apply effects itself: the Modifiers
## global (modifier_manager.gd) combines the modifiers of every owned upgrade
## and updates the stats they target. It is refused, changing nothing, if the id is
## unknown, the upgrade is unavailable (a prerequisite isn't owned yet, or an
## owned upgrade is mutually exclusive with it), it is already at its maximum
## level, or there isn't enough Data. Owned levels belong to the current game:
## a new game (Player reset) clears them.
##
## Devolving: devolve(id) removes one owned level of an upgrade and gives back
## its refund in Data (refund_value from the data if above 0, otherwise
## refund_percent of the price paid for that level, 50% by default in
## config/upgrade_config.tres, raised by the "refund_percent" upgrade effect).
## Prices: get_cost() applies the "upgrade_cost" upgrade effect.
## Its effects and upkeep go with it (Modifiers recalculates, reason
## "Devolved <name>"), and anything it excluded becomes available again. It is
## refused, changing nothing, if the upgrade isn't owned, or if another owned or
## researching upgrade needs it as a prerequisite (devolve that one first).
## Research in progress can't be devolved.
##
## Research time: an upgrade with research_time 0 takes effect at once. One
## with research_time above 0 starts researching instead: its Data is spent
## immediately, then it counts down one simulated hour per sim tick
## (research_time rounded up to whole hours) and, when the countdown reaches
## 0, gains its level and its effects apply ("Researched <name>"). While
## researching it can't be bought again, it doesn't yet count as owned for
## prerequisites, upkeep or effects, but it already rules out the upgrades
## it is mutually exclusive with. Any number of upgrades can research at the
## same time. Pausing stops the countdown and every speed gives the same
## result. A new game cancels research in progress.
##
## Upkeep: every simulated hour (SimClock.sim_tick, after the Player's income)
## each owned upgrade charges its upkeep ({resource: amount per hour} in the
## data), times its level. The amounts for each resource are added together and
## charged as one history entry per resource, reason "Upgrade upkeep". Data,
## Compute, Energy and AI Integrity are reduced; Exposure is a cost that
## rises (UPKEEP_RAISES). If there isn't enough, the resource just stops at 0
## (nothing else happens yet). Driven only by the simulation tick, so pausing
## stops it and every speed gives the same result.

## Phase 20: the fields a saved game stores (see SaveManager).
const SAVE_FIELDS := ["_levels", "_research", "_personality_done", "_paid", "_registered_ids", "_disabled"]

const UPGRADE_DEFINITION := preload("res://scripts/simulation/upgrade_definition.gd")
const CONFIG_PATH := "res://config/upgrade_config.tres"
## Reason recorded in the resource history for a purchase ("%s" = upgrade name).
const PURCHASE_REASON := "Purchased %s"
## Reason recorded in the resource history for hourly upkeep.
const UPKEEP_REASON := "Upgrade upkeep"
## Resources whose upkeep is paid by rising instead of falling (a cost you
## want to keep low).
const UPKEEP_RAISES: Array[StringName] = [&"exposure"]

## Emitted after definitions are (re)loaded.
signal upgrades_loaded(count: int)
## Emitted after an upgrade with no research time is bought; `level` is its
## new level.
signal upgrade_purchased(upgrade_id: String, level: int)
## A purchase was refused and nothing changed (Phase 22: the rejected-purchase
## sound). reason: "unavailable" (unknown, locked or excluded), "maxed",
## "researching", "no_player" or "data" (not enough Data).
signal purchase_refused(upgrade_id: String, reason: String)
## Emitted when an upgrade with research time is bought and starts researching.
signal research_started(upgrade_id: String, hours: int)
## Emitted every simulated hour that research is in progress, after the countdown.
signal research_progressed()
## Emitted when an upgrade finishes researching; `level` is its new level.
signal research_completed(upgrade_id: String, level: int)
## Emitted whenever an upgrade gains a level, bought instantly or researched;
## `reason` is "Purchased <name>" or "Researched <name>".
signal level_gained(upgrade_id: String, level: int, reason: String)
## Emitted when an upgrade loses a level by being devolved; `level` is its
## new level (0 = no longer owned); `reason` is "Devolved <name>".
signal level_lost(upgrade_id: String, level: int, reason: String)
## Emitted when owned upgrades are cleared for a new game.
signal owned_reset()
## A persistent AI personality change was applied (Step 327): the upgrade
## and what actually changed {characteristic: amount}.
signal personality_applied(upgrade_id: String, changes: Dictionary)
## Emitted when an owned upgrade is disabled (its effects switched off) or
## enabled again; `reason` is e.g. "Disabled <name>".
signal disabled_changed(upgrade_id: String, disabled: bool, reason: String)

## Reasons recorded when an upgrade is disabled / enabled ("%s" = name).
const DISABLED_REASON := "Disabled %s"
const ENABLED_REASON := "Enabled %s"

## Reason recorded when research finishes ("%s" = upgrade name).
const RESEARCHED_REASON := "Researched %s"
## Reason recorded for a devolution's refund and lost effects ("%s" = name).
const DEVOLVED_REASON := "Devolved %s"

## Share of the cost returned when devolving (percent), from config/upgrade_config.tres.
var refund_percent: float = 50.0

## Data file the current definitions came from.
var source_path: String = ""

var _defs := {}                       # id -> UpgradeDefinition
var _order := PackedStringArray()     # ids in file order
var _problems := PackedStringArray()
var _levels := {}                     # id -> owned level (only ids above 0)
var _research := {}                   # id -> simulated hours left (only ids researching)
var _personality_done := {}           # id -> {"changes": {characteristic: amount actually applied}} (Step 327)
var _paid := {}                       # id -> Data paid for each owned/researching level, oldest first
var _registered_ids := {}             # ids whose modifiers are registered with Modifiers
var _disabled := {}                   # owned ids whose effects are switched off


func _ready() -> void:
	var player := get_node_or_null(^"/root/Player")
	if player:
		player.player_reset.connect(clear_owned)
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): _on_sim_tick())
	var config := load_config()
	refund_percent = config.refund_percent
	load_file(config.upgrades_path)
	if config.print_summary:
		print("Upgrades: loaded %d upgrade definition(s) from %s%s" % [_order.size(), source_path,
			"" if _problems.is_empty() else " with %d problem(s)" % _problems.size()])
		for p in _problems:
			print("Upgrades:   ", p)


## The editable settings, or defaults if the file is missing.
static func load_config() -> Resource:
	if ResourceLoader.exists(CONFIG_PATH):
		return load(CONFIG_PATH)
	push_error("Upgrades: cannot open %s; using defaults" % CONFIG_PATH)
	return load("res://scripts/simulation/upgrade_config.gd").new()


## Replaces all definitions with the ones in `path`. Returns the number loaded.
## A missing or unreadable file leaves no upgrades and reports why.
func load_file(path: String) -> int:
	_defs.clear()
	_order.clear()
	_problems.clear()
	source_path = path
	if not FileAccess.file_exists(path):
		_problems.append("cannot open %s" % path)
		push_error("Upgrades: cannot open %s" % path)
		upgrades_loaded.emit(0)
		return 0
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		_problems.append("%s is not valid JSON (line %d: %s)" % [path, json.get_error_line(), json.get_error_message()])
		push_error("Upgrades: " + _problems[-1])
		upgrades_loaded.emit(0)
		return 0
	var parsed = json.data
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("upgrades")) != TYPE_ARRAY:
		_problems.append("%s has no \"upgrades\" list" % path)
		push_error("Upgrades: " + _problems[-1])
		upgrades_loaded.emit(0)
		return 0
	return load_entries(parsed.upgrades)


## Replaces all definitions with the given list of dictionaries (the same
## shape as the file's "upgrades" list). Returns the number loaded.
func load_entries(entries: Array) -> int:
	_defs.clear()
	_order.clear()
	_problems.clear()
	for i in entries.size():
		var e = entries[i]
		if typeof(e) != TYPE_DICTIONARY:
			_problems.append("entry %d skipped: not an object" % (i + 1))
			continue
		var d = UPGRADE_DEFINITION.from_dict(e)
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
		for p in d.prerequisites:
			for o in prerequisite_options(p):
				if not _defs.has(o):
					_problems.append("'%s': prerequisite '%s' doesn't exist" % [id, o])
		for x in d.exclusions:
			if not _defs.has(x):
				_problems.append("'%s': exclusion '%s' doesn't exist" % [id, x])
	for loop in _find_prerequisite_loops():
		_problems.append("prerequisite loop: %s (none of these could ever be bought)" % " → ".join(loop))
	# Owned levels and research for upgrades that no longer exist are dropped,
	# so a reload never leaves orphaned levels (or their effects) behind.
	for id in _levels.keys():
		if not _defs.has(id):
			_levels.erase(id)
	for id in _research.keys():
		if not _defs.has(id):
			_research.erase(id)
	for id in _paid.keys():
		if not _defs.has(id):
			_paid.erase(id)
	for id in _disabled.keys():
		if not _levels.has(id):
			_disabled.erase(id)
	# Re-register every source from scratch: removed upgrades lose theirs,
	# changed definitions register their new values.
	for id in _registered_ids.keys():
		_unregister_modifiers(id)
	for id in _levels.keys():
		_register_modifiers(id)
	upgrades_loaded.emit(_order.size())
	return _order.size()


## Number of upgrades loaded.
func get_count() -> int:
	return _order.size()


## True if an upgrade with this id is loaded.
func has_upgrade(id: String) -> bool:
	return _defs.has(id)


## The definition with this id (a copy), or null if there is none.
func get_definition(id: String) -> RefCounted:
	return _defs[id].copy() if _defs.has(id) else null


## All upgrade ids, in file order.
func get_ids() -> PackedStringArray:
	return _order.duplicate()


## All definitions (copies), in file order.
func get_all() -> Array:
	return Array(_order).map(func(id): return _defs[id].copy())


## Definitions in one category (copies), in file order.
func get_by_category(category: String) -> Array:
	return Array(_order).filter(func(id): return _defs[id].category == category).map(func(id): return _defs[id].copy())


## Definitions of one tier (copies), in file order.
func get_by_tier(tier: int) -> Array:
	return Array(_order).filter(func(id): return _defs[id].tier == tier).map(func(id): return _defs[id].copy())


## Every category used, in order of first appearance.
func get_categories() -> PackedStringArray:
	var out := PackedStringArray()
	for id in _order:
		if not out.has(_defs[id].category):
			out.append(_defs[id].category)
	return out


## Problems found while loading, as readable messages (empty if none).
func get_load_problems() -> PackedStringArray:
	return _problems.duplicate()


## Level the player owns of this upgrade this game (0 = not owned).
func get_level(id: String) -> int:
	return _levels.get(id, 0)


## True if the upgrade is owned at its maximum level (can't be bought again).
func is_maxed(id: String) -> bool:
	return _defs.has(id) and get_level(id) >= _defs[id].max_level


## Prerequisites of the upgrade that the player doesn't own yet, in the order
## listed (empty if all are owned, or it has none).
func get_missing_prerequisites(id: String) -> PackedStringArray:
	var out := PackedStringArray()
	if _defs.has(id):
		for p in _defs[id].prerequisites:
			if not is_prerequisite_met(p):
				out.append(p)
	return out


## The upgrade ids of one prerequisite entry. A plain id is one option (ALL:
## every entry must be met); "a|b|c" lists alternatives (ANY: owning one of
## them meets the entry). Both can be mixed in one upgrade's prerequisites.
static func prerequisite_options(entry: String) -> PackedStringArray:
	var out := PackedStringArray()
	for o in entry.split("|", false):
		if o.strip_edges() != "":
			out.append(o.strip_edges())
	return out


## True if a prerequisite entry is met: any one of its options is owned.
func is_prerequisite_met(entry: String) -> bool:
	return Array(prerequisite_options(entry)).any(func(o): return get_level(o) > 0)


## A prerequisite entry as readable text: "Leviathan", or for alternatives
## "Leviathan or Wraith or Oracle".
func describe_prerequisite(entry: String) -> String:
	var names := PackedStringArray()
	for o in prerequisite_options(entry):
		names.append(_defs[o].name if _defs.has(o) else o)
	return " or ".join(names)


## True if two upgrades can't be owned together: either lists the other in its
## exclusions, or both have the same (non-empty) exclusive_group.
func are_exclusive(a: String, b: String) -> bool:
	if a == b or not _defs.has(a) or not _defs.has(b):
		return false
	var da = _defs[a]
	var db = _defs[b]
	return da.exclusions.has(b) or db.exclusions.has(a) or (da.exclusive_group != "" and da.exclusive_group == db.exclusive_group)


## Every upgrade that is mutually exclusive with this one, owned or not
## (listed in its exclusions, or listing it in theirs), in file order.
func get_exclusive_with(id: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not _defs.has(id):
		return out
	for other in _order:
		if other != id and are_exclusive(id, other):
			out.append(other)
	return out


## Owned (or researching) upgrades that rule this one out (mutually
## exclusive), in file order.
## Exclusions work both ways: A is blocked if an owned upgrade lists A in its
## exclusions, or if A lists an owned upgrade in its own exclusions, so the
## data only needs to name the pair once.
func get_blocking_exclusions(id: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not _defs.has(id):
		return out
	for other in _order:
		if other != id and (get_level(other) > 0 or is_researching(other)) \
				and are_exclusive(id, other):
			out.append(other)
	return out


## True if the upgrade is being researched right now.
func is_researching(id: String) -> bool:
	return _research.has(id)


## Simulated hours left until the upgrade's research finishes (0 if it isn't
## researching).
func get_research_remaining(id: String) -> int:
	return _research.get(id, 0)


## Ids of every upgrade being researched, in file order.
func get_researching_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for id in _order:
		if _research.has(id):
			out.append(id)
	return out


## True if the upgrade can be offered for purchase: it exists, every
## prerequisite is owned, and no owned upgrade excludes it. (Cost and maximum
## level are checked separately.)
func is_available(id: String) -> bool:
	return _defs.has(id) and get_missing_prerequisites(id).is_empty() and get_blocking_exclusions(id).is_empty() and not is_endgame_locked(id)


## (Step 347) True while an endgame-only upgrade waits for the endgame.
func is_endgame_locked(id: String) -> bool:
	if not _defs.has(id) or not _defs[id].requires_endgame:
		return false
	var eg := get_node_or_null(^"/root/Endgame")
	return eg == null or not eg.is_active()


## Buys one level of the upgrade with this id for the Player: spends its cost
## in Data, then gains the level at once (research_time 0) or starts
## researching it. Returns true if bought; false (and changes nothing) if the
## id is unknown, a prerequisite isn't owned yet, an owned upgrade excludes
## it, it is already researching, it is already at its maximum level, or
## there isn't enough Data.
func purchase(id: String) -> bool:
	if not is_available(id) or is_maxed(id) or is_researching(id):
		purchase_refused.emit(id, "maxed" if is_maxed(id) else ("researching" if is_researching(id) else "unavailable"))
		return false
	var player := get_node_or_null(^"/root/Player")
	if player == null or player.get_state() == null:
		push_error("Upgrades: Player not found; cannot buy '%s'" % id)
		purchase_refused.emit(id, "no_player")
		return false
	var d = _defs[id]
	var state = player.get_state()
	var reason := PURCHASE_REASON % d.name
	var price := get_cost(id)
	if not state.try_spend_data(price, reason):
		purchase_refused.emit(id, "data")
		return false
	if not _paid.has(id):
		_paid[id] = []
	_paid[id].append(price)
	if d.research_time > 0.0:
		_research[id] = get_research_hours(id)
		research_started.emit(id, _research[id])
		return true
	_levels[id] = get_level(id) + 1
	_register_modifiers(id)
	_apply_personality(id)
	upgrade_purchased.emit(id, _levels[id])
	level_gained.emit(id, _levels[id], reason)
	return true


## Data the upgrade costs now: its cost scaled by the "upgrade_cost" upgrade
## effect (e.g. ×0.95 with Efficient Allocation). 0 for unknown ids.
func get_cost(id: String) -> float:
	return _defs[id].cost * _effect("upgrade_cost") if _defs.has(id) else 0.0


## Share of the price returned when devolving, in percent: refund_percent
## (config/upgrade_config.tres) changed by the "refund_percent" upgrade effect
## (e.g. +15 with Resource Recycling → 65), kept within 0–100.
func get_refund_percent() -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	var v: float = mods.get_value("refund_percent", refund_percent) if mods else refund_percent
	return clampf(v, 0.0, 100.0)


## Base value of an effect target this manager owns, for previews
## ("refund_percent": the configured refund share), or null.
func get_effect_base(target: String) -> Variant:
	return refund_percent if target == "refund_percent" else null


## Data returned for devolving one level of the upgrade: its refund_value if
## above 0, otherwise get_refund_percent() of the price actually paid for
## that level (or, if not owned, of its current cost). 0 for unknown ids.
func get_refund(id: String) -> float:
	if not _defs.has(id):
		return 0.0
	var d = _defs[id]
	if d.refund_value > 0.0:
		return d.refund_value
	var paid: float = _paid[id][-1] if _paid.has(id) and not _paid[id].is_empty() else get_cost(id)
	return paid * get_refund_percent() / 100.0


## Owned or researching upgrades that list this one as a prerequisite, in
## file order (while any exist, its last level can't be devolved).
func get_dependents(id: String) -> PackedStringArray:
	var out := PackedStringArray()
	for other in _order:
		if not (get_level(other) > 0 or is_researching(other)):
			continue
		for p in _defs[other].prerequisites:
			var opts := prerequisite_options(p)
			# needed unless another option of the same entry is also owned
			if opts.has(id) and not Array(opts).any(func(o): return o != id and get_level(o) > 0):
				out.append(other)
				break
	return out


## True if devolve(id) would succeed now.
func can_devolve(id: String) -> bool:
	if get_level(id) < 1:
		return false
	return get_level(id) > 1 or get_dependents(id).is_empty()


## Removes one owned level of the upgrade and refunds Data (see get_refund).
## Returns true if devolved; false (and changes nothing) if it isn't owned
## or a dependent upgrade still needs it.
func devolve(id: String) -> bool:
	if not can_devolve(id):
		return false
	var player := get_node_or_null(^"/root/Player")
	if player == null or player.get_state() == null:
		push_error("Upgrades: Player not found; cannot devolve '%s'" % id)
		return false
	var reason := DEVOLVED_REASON % _defs[id].name
	var refund := get_refund(id)
	if refund > 0.0:
		player.get_state().change_value(&"data", refund, reason)
	_levels[id] = get_level(id) - 1
	if _levels[id] <= 0:
		_levels.erase(id)
		_disabled.erase(id)   # no longer owned
	if _paid.has(id) and not _paid[id].is_empty():
		_paid[id].pop_back()
	_register_modifiers(id)
	level_lost.emit(id, get_level(id), reason)
	return true


# One simulated hour: charge upkeep for what is owned, then move research on
# (so a finished upgrade's upkeep starts the following hour).
func _on_sim_tick() -> void:
	charge_upkeep()
	advance_research()


## Moves every research in progress one simulated hour closer to finishing,
## in file order; those that reach 0 gain their level. Called every sim tick.
func advance_research() -> void:
	if _research.is_empty():
		return
	for id in get_researching_ids():
		_research[id] -= 1
		if _research[id] <= 0:
			_research.erase(id)
			_levels[id] = get_level(id) + 1
			_register_modifiers(id)
			_apply_personality(id)
			research_completed.emit(id, _levels[id])
			level_gained.emit(id, _levels[id], RESEARCHED_REASON % _defs[id].name)
	research_progressed.emit()


## Simulated hours researching this upgrade would take now: its research_time
## scaled by the "research_time" upgrade effect and divided by the
## "research_efficiency" one (+25% efficiency = ÷1.25), rounded up, at
## least 1. 0 if it has no research time.
func get_research_hours(id: String) -> int:
	if not _defs.has(id) or _defs[id].research_time <= 0.0:
		return 0
	var efficiency := maxf(0.01, _effect("research_efficiency"))
	return maxi(1, ceili(_defs[id].research_time * _effect("research_time") / efficiency - 1e-9))


## Total upkeep per simulated hour of every owned upgrade (each times its
## level), each resource scaled by its "upkeep_<resource>" upgrade effect (and
## Exposure also by "exposure_gain" and "passive_exposure_gain"):
## {resource: amount}, only resources with an amount above 0.
func get_total_upkeep() -> Dictionary:
	var total := {}
	for id in get_owned_ids():
		var level := get_level(id)
		for r in _defs[id].upkeep:
			total[r] = total.get(r, 0.0) + float(_defs[id].upkeep[r]) * level
	for r in total.keys():
		total[r] *= _effect("upkeep_" + String(r)) * _effect("upkeep")   # "upkeep": all upkeep (Hibernation ×0)
		if String(r) == "energy":
			total[r] *= _effect("energy_consumption")
		# Exposure from upkeep is passive Exposure gain: both concealment effects apply
		if String(r) == "exposure":
			total[r] *= _effect("exposure_gain") * _effect("passive_exposure_gain")
		if total[r] <= 0.0:
			total.erase(r)
	return total


# Multiplier from owned upgrades for an effect target (1 = no change).
func _effect(target: String) -> float:
	var mods := get_node_or_null(^"/root/Modifiers")
	return maxf(0.0, mods.get_value(target, 1.0)) if mods else 1.0


## Charges one simulated hour of upkeep to the Player (called every sim tick).
## Resources are charged in PlayerState.RESOURCES order.
func charge_upkeep() -> void:
	var total := get_total_upkeep()
	if total.is_empty():
		return
	var player := get_node_or_null(^"/root/Player")
	if player == null or player.get_state() == null:
		return
	var state = player.get_state()
	for r in state.RESOURCES:
		var amount: float = total.get(String(r), 0.0)
		if amount > 0.0:
			state.change_value(r, amount if UPKEEP_RAISES.has(r) else -amount, UPKEEP_REASON)


## Ids of every upgrade owned this game (level 1 or more), in file order.
func get_owned_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for id in _order:
		if get_level(id) > 0:
			out.append(id)
	return out


## Disables (true) or re-enables (false) an owned upgrade (Phase 11). A
## disabled upgrade stays owned, keeps its level and can still be devolved,
## but none of its effects count: its modifiers are unregistered and the
## Modifiers engine recalculates at once (disabled_changed). Enabling it
## registers them again. Returns false (and changes nothing) if the upgrade
## isn't owned, or is already in that state. Upkeep is still charged while
## disabled. Disabled upgrades are cleared on a new game.
## (Step 330) Disabling is tracked per reason ("" = the general switch;
## "malfunction" = Cognitive Fragmentation, …): the upgrade stays disabled
## while any reason remains, so removing one reason never re-enables an
## upgrade something else still disables. Returns true if that reason
## changed; disabled_changed fires only when the upgrade actually switches.
func set_disabled(id: String, disabled: bool, reason: String = "") -> bool:
	if get_level(id) < 1:
		return false
	var reasons: Dictionary = _disabled.get(id, {})
	if reasons.has(reason) == disabled:
		return false
	var was := is_disabled(id)
	if disabled:
		reasons[reason] = true
		_disabled[id] = reasons
	else:
		reasons.erase(reason)
		if reasons.is_empty():
			_disabled.erase(id)
	if was != is_disabled(id):
		_register_modifiers(id)
		disabled_changed.emit(id, disabled, (DISABLED_REASON if disabled else ENABLED_REASON) % _defs[id].name)
	return true


## Why an owned upgrade is disabled (its reasons; [] if it isn't).
func get_disabled_reasons(id: String) -> Array:
	return _disabled.get(id, {}).keys()


## True if the upgrade is owned but disabled (its effects switched off).
func is_disabled(id: String) -> bool:
	return _disabled.has(id)


## Ids of owned upgrades whose effects count (owned and not disabled), in
## file order.
func get_active_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for id in get_owned_ids():
		if not is_disabled(id):
			out.append(id)
	return out


# Registers an owned upgrade's flat ("add"), additive percentage ("percent")
# and special multiplicative ("multiply") modifiers with the Modifiers engine
# against named statistics, counted once per level (Phase 11); an
# upgrade no longer owned has its registrations removed. Called whenever a
# level changes, before the level_gained / level_lost signal that makes the
# engine recalculate.
func _register_modifiers(id: String) -> void:
	_unregister_modifiers(id)
	var mods := get_node_or_null(^"/root/Modifiers")
	var level := get_level(id)
	if mods == null or level < 1 or not _defs.has(id) or is_disabled(id):
		return   # not owned, or disabled: no effects
	for m in _defs[id].modifiers:
		var cond: Dictionary = m.get("condition", {}) if typeof(m.get("condition")) == TYPE_DICTIONARY else {}
		match String(m.get("operation", "")):
			"add":
				mods.register_flat(id, String(m.get("target", "")), float(m.get("value", 0.0)), level, cond)
			"percent":
				mods.register_percent(id, String(m.get("target", "")), float(m.get("value", 0.0)), level, cond)
			"multiply":
				mods.register_multiplier(id, String(m.get("target", "")), float(m.get("value", 0.0)), level, cond)
	_registered_ids[id] = true


func _unregister_modifiers(id: String) -> void:
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods:
		mods.unregister_source(id)
	_registered_ids.erase(id)


## Forgets every owned upgrade and cancels research in progress (a new game). Doesn't undo their effects:
## the Player reset that triggers this has already restored the starting stats.
func clear_owned() -> void:
	for id in _levels.keys():
		_unregister_modifiers(id)
	_levels.clear()
	_disabled.clear()
	_research.clear()
	_paid.clear()
	_personality_done.clear()   # a new campaign
	owned_reset.emit()


# Groups of upgrades whose prerequisites form a loop, each listed as a path
# that returns to its start (e.g. ["a", "b", "a"]). Each loop is reported once.
func _find_prerequisite_loops() -> Array:
	var loops := []
	var seen_sets := {}
	var state := {}   # id -> 1 visiting, 2 done
	var stack: Array = []
	var visit := func(self_ref: Callable, id: String) -> void:
		state[id] = 1
		stack.append(id)
		var deps := PackedStringArray()
		for entry in _defs[id].prerequisites:
			deps.append_array(prerequisite_options(entry))
		for p in deps:
			if not _defs.has(p):
				continue
			if state.get(p, 0) == 1:
				var loop: Array = stack.slice(stack.find(p)) + [p]
				var sorted_ids: Array = loop.slice(0, -1)
				sorted_ids.sort()
				var key := ",".join(PackedStringArray(sorted_ids))
				if not seen_sets.has(key):
					seen_sets[key] = true
					loops.append(PackedStringArray(loop))
			elif state.get(p, 0) == 0:
				self_ref.call(self_ref, p)
		stack.pop_back()
		state[id] = 2
	for id in _order:
		if state.get(id, 0) == 0:
			visit.call(visit, id)
	return loops


# ---- persistent AI personality changes (Phase 16, Step 327) -----------------

## Applies an upgrade's personality changes the first time its research
## completes in this campaign (never again: not on later levels, not after
## devolving and buying it again). They change the stored characteristic
## (PlayerState, kept within 0–100), so devolving or disabling the upgrade
## never reverses them. Returns what actually changed.
func _apply_personality(id: String) -> Dictionary:
	var d = _defs.get(id)
	if d == null or d.personality.is_empty() or _personality_done.has(id):
		return {}
	var player := get_node_or_null(^"/root/Player")
	var s = player.get_state() if player else null
	if s == null:
		return {}
	var applied := {}
	for k in d.personality:
		var before: float = s.get_value(StringName(k))
		var after: float = s.change_value(StringName(k), float(d.personality[k]), "Upgrade: %s (permanent)" % d.name)
		applied[k] = after - before
	_personality_done[id] = {"changes": applied}
	personality_applied.emit(id, applied.duplicate())
	return applied


## Whether the upgrade has already applied its personality changes this campaign.
func has_applied_personality(id: String) -> bool:
	return _personality_done.has(id)


## Every applied personality change this campaign (for saving): id -> {"changes"}.
func get_personality_applied() -> Dictionary:
	return _personality_done.duplicate(true)


func restore_personality_applied(done: Dictionary) -> void:
	_personality_done = done.duplicate(true)
