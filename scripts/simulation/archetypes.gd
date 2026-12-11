extends Node
## Starting AI archetypes (Phase 19, Steps 376–384), the "Archetypes" autoload.
##
## Loads data/archetypes/archetypes.json and applies the chosen archetype with
## the same generic code for every one (Step 384): its modifiers through the
## existing modifier system from the single source "archetype" (not
## strengthened by the AI's bonuses), its random modifiers rolled once per
## campaign (Chaos) and stored, and its starting resources set on the fresh
## campaign. No archetype id appears in code: new archetypes are data only.
##
## No archetype ("") is the plain baseline, used when the game scene is opened
## without the new-game screen. The choice survives a new game (re-applied on
## Player reset) until another is chosen.

## Phase 20: the fields a saved game stores (see SaveManager).
const SAVE_FIELDS := ["current_id", "rolled", "roll_seed"]

const DATA_PATH := "res://data/archetypes/archetypes.json"
const SOURCE := "archetype"
const DEFINITION := preload("res://scripts/simulation/archetype_definition.gd")

signal archetype_changed(id: String)

var _defs := {}
var _order: Array = []
var _problems := PackedStringArray()
var current_id := ""
var rolled: Array = []          # the random modifiers picked this campaign
var roll_seed := 0

var _player: Node
var _mods: Node


func _ready() -> void:
	_player = get_node_or_null(^"/root/Player")
	_mods = get_node_or_null(^"/root/Modifiers")
	load_file(DATA_PATH)
	if _player:
		_player.player_reset.connect(_on_player_reset)
		_player.starting_country_chosen.connect(func(_c): _announce())


func load_file(path: String) -> int:
	_defs.clear()
	_order.clear()
	_problems = PackedStringArray()
	var d = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(d) != TYPE_DICTIONARY:
		_problems.append("cannot read %s" % path)
		push_error("Archetypes: cannot read %s" % path)
		return 0
	var has_stat := func(s: String) -> bool: return _mods == null or _mods.registry == null or _mods.registry.has_stat(s)
	for e in d.get("archetypes", []):
		var a = DEFINITION.from_dict(e)
		_problems.append_array(a.get_problems(has_stat))
		if a.id == "" or _defs.has(a.id):
			if _defs.has(a.id):
				_problems.append("duplicate archetype '%s'" % a.id)
			continue
		_defs[a.id] = a
		_order.append(a.id)
	return _order.size()


func get_ids() -> PackedStringArray:
	return PackedStringArray(_order)


func get_definition(id: String) -> RefCounted:
	return _defs.get(id)


func get_current() -> RefCounted:
	return _defs.get(current_id)


func get_load_problems() -> PackedStringArray:
	return _problems


## Chooses the campaign's archetype ("" = none) and applies it now: modifiers,
## a fresh random roll (seed -1 = a new random seed, stored), then the
## starting resources. Before the campaign has begun (no starting country)
## the player is first reset, so no earlier archetype's start lingers.
## False if unknown.
func set_archetype(id: String, seed_value: int = -1) -> bool:
	if id != "" and not _defs.has(id):
		return false
	current_id = id
	roll_seed = seed_value if seed_value >= 0 else randi()
	rolled = roll_random(get_current(), roll_seed)
	_apply_modifiers()
	if _player and _player.starting_country_id == "":
		_player.reset()   # a campaign not yet begun: the plain start, then this archetype's (via player_reset)
	else:
		apply_starting_resources()
	archetype_changed.emit(id)
	return true


## The random modifiers an archetype picks with a seed (none if it has none).
static func roll_random(a: RefCounted, seed_value: int) -> Array:
	if a == null or a.random_modifiers.is_empty():
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pool: Array = a.random_modifiers.pool.duplicate(true)
	var out := []
	for i in mini(int(a.random_modifiers.count), pool.size()):
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out


## Every modifier in force: the archetype's own, then its rolled ones.
func get_active_modifiers() -> Array:
	var a = get_current()
	return [] if a == null else a.modifiers + rolled


func _apply_modifiers() -> void:
	if _mods == null:
		return
	_mods.unregister_source(SOURCE)
	for m in get_active_modifiers():
		match String(m.operation):
			"add":
				_mods.register_flat(SOURCE, m.target, m.value, 1, {}, false)
			"percent":
				_mods.register_percent(SOURCE, m.target, m.value, 1, {}, false)
			"multiply":
				_mods.register_multiplier(SOURCE, m.target, m.value, 1, {}, false)
	_mods.refresh("Archetype: %s" % (get_current().name if get_current() else "none"))


## Sets the archetype's starting resources on the current (fresh) campaign.
func apply_starting_resources() -> void:
	var a = get_current()
	if a == null or _player == null:
		return
	var s = _player.get_state()
	for k in a.starting_resources:
		var v: float = a.starting_resources[k]
		if k == "ai_integrity":
			v = s.max_ai_integrity * v / 100.0
		s.set_value(StringName(k), v)


func _on_player_reset() -> void:
	if current_id != "":
		apply_starting_resources()


func _announce() -> void:
	var a = get_current()
	var intel := get_node_or_null(^"/root/Intel")
	if a == null or intel == null or not intel.has_method("post"):
		return
	var text: String = "ARCHETYPE %s: %s" % [a.name.to_upper(), a.starting_description]
	if not rolled.is_empty():
		text += " This campaign: " + ", ".join(PackedStringArray(rolled.map(func(m): return describe_modifier(m)))) + "."
	intel.post("archetype", text)


## A modifier in words, e.g. "Passive Data ×1.3", "Research efficiency +30%".
func describe_modifier(m: Dictionary) -> String:
	var label: String = _mods.get_label(m.target) if _mods and _mods.has_method("get_label") else String(m.target)
	match String(m.operation):
		"multiply":
			return "%s ×%s" % [label, fmt(m.value)]
		"percent":
			return "%s %s%s%%" % [label, "+" if m.value >= 0 else "", fmt(m.value)]
	return "%s %s%s" % [label, "+" if m.value >= 0 else "", fmt(m.value)]


## A number without a trailing ".0" (60 → "60", 1.25 → "1.25").
static func fmt(v: float) -> String:
	return str(int(roundf(v))) if is_equal_approx(v, roundf(v)) else str(snappedf(v, 0.01))


## Save state (pending: save/load, Steps 385–398).
func get_state() -> Dictionary:
	return {"archetype": current_id, "roll_seed": roll_seed}


func restore_state(d: Dictionary) -> void:
	var id := String(d.get("archetype", ""))
	current_id = id if (id == "" or _defs.has(id)) else ""
	roll_seed = int(d.get("roll_seed", 0))
	rolled = roll_random(get_current(), roll_seed)
	_apply_modifiers()
	archetype_changed.emit(current_id)
