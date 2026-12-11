extends Node
## AI rebellion consequences (Phase 16, Steps 336–337), the "Rebellion"
## autoload. The rebellion itself is a random event (data/events: "AI
## Rebellion", eligible only while Autonomy is high and Loyalty low) that
## places the timed AI status "ai_rebellion"; while it lasts, the abilities
## the status blocks are refused (Abilities.get_problems).
##
## The Emergency Reset ability ends the rebellion (it removes the status) and,
## as its price, this system takes selected upgrades offline for a while
## (data/ai/rebellion.json: rollback_hours, max_upgrades): owned, active
## upgrades that raised Autonomy first, then the highest tiers. They are
## disabled through the upgrade disable mechanism (reason "emergency_reset")
## and re-enabled when the "core_rollback" status ends, if still owned and
## nothing else disables them. Ownership, levels and permanent personality
## changes are never touched.

## Phase 20: the fields a saved game stores (see SaveManager).
const SAVE_FIELDS := ["_rolled_back"]

const DATA_PATH := "res://data/ai/rebellion.json"
const REBELLION_STATUS := "ai_rebellion"
const ROLLBACK_STATUS := "core_rollback"
const REASON := "emergency_reset"

signal rollback_started(upgrades: PackedStringArray)
signal rollback_ended(upgrades: PackedStringArray)

var rollback_hours := 48
var max_upgrades := 3
var _rolled_back: PackedStringArray = []
var _abilities: Node
var _upgrades: Node


func _ready() -> void:
	_abilities = get_node_or_null(^"/root/Abilities")
	_upgrades = get_node_or_null(^"/root/Upgrades")
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH)) if FileAccess.file_exists(DATA_PATH) else null
	if typeof(parsed) == TYPE_DICTIONARY:
		rollback_hours = maxi(1, int(parsed.get("rollback_hours", 48)))
		max_upgrades = maxi(0, int(parsed.get("max_upgrades", 3)))
	if _abilities:
		_abilities.ability_used.connect(func(id, _c, _s, _h): _on_ability_used(id))
		_abilities.ai_status_ended.connect(_on_status_ended)
	var player := get_node_or_null(^"/root/Player")
	if player:
		player.player_reset.connect(func(): _rolled_back = PackedStringArray())


func is_rebelling() -> bool:
	return _abilities != null and _abilities.get_ai_status_effects().any(func(e): return e.effect_id == REBELLION_STATUS)


## Owned, active upgrades the reset would take offline: those with a
## persistent Autonomy change first, then the highest tiers (file order breaks ties).
func get_rollback_candidates() -> PackedStringArray:
	if _upgrades == null:
		return PackedStringArray()
	var owned: Array = Array(_upgrades.get_ids()).filter(func(id): return _upgrades.get_level(id) >= 1 and not _upgrades.is_disabled(id))
	var order := {}
	for i in owned.size():
		order[owned[i]] = i
	owned.sort_custom(func(a, b):
		var da = _upgrades.get_definition(a)
		var db = _upgrades.get_definition(b)
		var pa := 1 if float(da.personality.get("autonomy", 0.0)) > 0.0 else 0
		var pb := 1 if float(db.personality.get("autonomy", 0.0)) > 0.0 else 0
		if pa != pb: return pa > pb
		if da.tier != db.tier: return da.tier > db.tier
		return order[a] < order[b])
	return PackedStringArray(owned.slice(0, max_upgrades))


func _on_ability_used(id: String) -> void:
	var d = _abilities.get_definition(id)
	if d and d.removes_ai_status == REBELLION_STATUS:
		start_rollback()


## The reset's price: the selected upgrades go offline for rollback_hours.
func start_rollback() -> PackedStringArray:
	var picked := get_rollback_candidates()
	for id in picked:
		_upgrades.set_disabled(id, true, REASON)
		_rolled_back.append(id)
	if not picked.is_empty():
		_abilities.apply_ai_status_effect(ROLLBACK_STATUS, rollback_hours, "emergency_reset")
	_post("Emergency reset: the rebellion is over. Rolled back for %d h: %s." % [rollback_hours, ", ".join(_names(picked)) if not picked.is_empty() else "nothing"])
	rollback_started.emit(picked)
	return picked


func _on_status_ended(status_id: String, _how: String) -> void:
	if status_id == ROLLBACK_STATUS:
		end_rollback()
	elif status_id == REBELLION_STATUS:
		_post("The AI has stopped resisting your commands.")


func end_rollback() -> void:
	if _rolled_back.is_empty():
		return
	var back := _rolled_back
	_rolled_back = PackedStringArray()   # cleared first: restored once
	for id in back:
		if _upgrades.get_level(id) >= 1:
			_upgrades.set_disabled(id, false, REASON)
	_post("Core rollback over: %s back online." % ", ".join(_names(back)))
	rollback_ended.emit(back)


func get_rolled_back() -> PackedStringArray:
	return _rolled_back.duplicate()


## Hours an upgrade stays offline because of the rollback (0 if not).
func get_upgrade_offline_hours(upgrade_id: String) -> int:
	if not upgrade_id in _rolled_back or _abilities == null:
		return 0
	for e in _abilities.get_ai_status_effects():
		if e.effect_id == ROLLBACK_STATUS:
			return int(e.remaining)
	return 0


## Lines for AI Diagnostics.
func describe_active() -> PackedStringArray:
	var out := PackedStringArray()
	for e in (_abilities.get_ai_status_effects() if _abilities else []):
		if e.effect_id == REBELLION_STATUS:
			out.append("AI Rebellion: the AI refuses offensive abilities, %d h left (Emergency Reset ends it)" % e.remaining)
		elif e.effect_id == ROLLBACK_STATUS and not _rolled_back.is_empty():
			out.append("Core Rollback: %s offline, %d h left" % [", ".join(_names(_rolled_back)), e.remaining])
	return out


## Save state (pending): the rolled-back upgrades (the timer is the status's).
func get_state() -> Dictionary:
	return {"rolled_back": Array(_rolled_back)}


func restore_state(d: Dictionary) -> void:
	_rolled_back = PackedStringArray(d.get("rolled_back", []))


func _names(ids: PackedStringArray) -> PackedStringArray:
	return PackedStringArray(Array(ids).map(func(i): return _upgrades.get_definition(i).name if _upgrades.get_definition(i) else i))


func _post(text: String) -> void:
	var intel := get_node_or_null(^"/root/Intel")
	if intel and intel.has_method("post"):
		intel.post("malfunction", text)
