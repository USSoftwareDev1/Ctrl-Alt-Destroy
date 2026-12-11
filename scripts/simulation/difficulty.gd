extends Node
## Difficulty (Phase 19, Steps 368–375), the "Difficulty" autoload.
##
## Loads the DifficultyProfiles in data/rules/difficulty.json (Casual, Normal,
## Brutal, Nightmare) and applies the chosen one through the existing
## modifier system (Step 374): one "multiply" modifier per multiplier that
## isn't ×1, all from the single identifiable source "difficulty", and not
## strengthened by the AI's bonuses (it isn't one). Crisis event variability
## becomes a multiplier on event_probability (crisis-modified random events).
## The setting survives a new game; it changes only when chosen again.
## Step 375: get_state / restore_state carry it in saved games (save/load
## arrives with Steps 385–398).

## Phase 20: the fields a saved game stores (see SaveManager).
const SAVE_FIELDS := ["current_id"]

const DATA_PATH := "res://data/rules/difficulty.json"
const SOURCE := "difficulty"
const PROFILE := preload("res://scripts/simulation/difficulty_profile.gd")

signal difficulty_changed(id: String)

var default_id := "normal"
var variability_levels := {}      # level -> event_probability multiplier
var _profiles := {}               # id -> DifficultyProfile
var _order: Array = []
var _problems := PackedStringArray()
var current_id := ""


func _ready() -> void:
	load_file(DATA_PATH)
	set_difficulty(default_id)


func load_file(path: String) -> int:
	_profiles.clear()
	_order.clear()
	_problems = PackedStringArray()
	var d = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(d) != TYPE_DICTIONARY:
		_problems.append("cannot read %s" % path)
		push_error("Difficulty: cannot read %s" % path)
		return 0
	default_id = String(d.get("default", "normal"))
	variability_levels = {}
	var lv = d.get("event_variability", {})
	for k in lv:
		variability_levels[String(k)] = maxf(0.0, float(lv[k]))
	for e in d.get("difficulties", []):
		var p = PROFILE.from_dict(e)
		_problems.append_array(p.get_problems(variability_levels))
		if p.id == "" or _profiles.has(p.id):
			if _profiles.has(p.id):
				_problems.append("duplicate difficulty '%s'" % p.id)
			continue
		_profiles[p.id] = p
		_order.append(p.id)
	if not _profiles.has(default_id):
		_problems.append("default difficulty '%s' is not defined" % default_id)
	return _order.size()


func get_ids() -> PackedStringArray:
	return PackedStringArray(_order)


func get_profile(id: String) -> RefCounted:
	return _profiles.get(id)


func get_current() -> RefCounted:
	return _profiles.get(current_id)


func get_load_problems() -> PackedStringArray:
	return _problems


## The event_probability multiplier of a profile's event variability.
func get_event_factor(id: String = "") -> float:
	var p = get_profile(current_id if id == "" else id)
	return float(variability_levels.get(p.event_variability, 1.0)) if p else 1.0


## Chooses a difficulty and (re)applies its modifiers. False if unknown.
func set_difficulty(id: String) -> bool:
	var p = get_profile(id)
	if p == null:
		return false
	current_id = id
	_apply(p)
	difficulty_changed.emit(id)
	return true


func _apply(p: RefCounted) -> void:
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods == null:
		return
	mods.unregister_source(SOURCE)
	for k in PROFILE.MODIFIER_TARGETS:
		var f: float = p.get(k)
		if not is_equal_approx(f, 1.0):
			mods.register_multiplier(SOURCE, PROFILE.MODIFIER_TARGETS[k], f, 1, {}, false)
	var ef := get_event_factor(p.id)
	if not is_equal_approx(ef, 1.0):
		mods.register_multiplier(SOURCE, "event_probability", ef, 1, {}, false)
	mods.refresh("Difficulty: %s" % p.name)


## Step 375: the difficulty for a saved game.
func get_state() -> Dictionary:
	return {"difficulty": current_id}


func restore_state(d: Dictionary) -> void:
	var id := String(d.get("difficulty", default_id))
	if not set_difficulty(id):
		set_difficulty(default_id)
