extends Node
## Campaign set-up (Phase 24, Steps 470–474), the "Scenario" autoload.
##
## What a campaign was started with, beyond difficulty and archetype:
##   mode               "standard" | "custom" (a Custom Scenario, Step 472) |
##                      "daily" (the daily seeded challenge, Step 474)
##   world_seed         the world it was built from (Step 473); the designed
##                      world unless a seed was entered
##   starting_modifiers unlockable starting bonuses (Step 470), applied with
##                      the same generic code as archetype modifiers, one
##                      modifier source per bonus ("start:<id>")
##   custom             a Custom Scenario's starting conditions
##   daily_date         the daily challenge's local date ("2026-12-13")
##
## Everything here is data (data/scenario/scenario.json). Set-up is applied
## once when the campaign is fresh (Player reset; the foothold influence
## when the starting country is chosen); after that the campaign runs on the
## ordinary rules. Saved with the game (optional system: older saves are
## standard campaigns).

const DATA_PATH := "res://data/scenario/scenario.json"
const SOURCE_PREFIX := "start:"
const MODES := ["standard", "custom", "daily"]

## Phase 20 save contract.
const SAVE_FIELDS := ["mode", "world_seed", "seed_text", "starting_modifiers", "custom", "daily_date"]

signal scenario_changed()

var max_starting_modifiers := 2
var modifier_defs := {}          # id -> definition
var modifier_order: Array = []
var custom_specs := {}           # key -> {label, glyph, min, max, step, default}
var custom_order: Array = []
var daily_config := {}
var default_world_seed := 0
var default_max_days := 365

var mode := "standard"
var world_seed := 0
var seed_text := ""              # what the player typed ("" = the designed world)
var starting_modifiers: Array = []
var custom := {}
var daily_date := ""

var _player: Node
var _mods: Node


func _ready() -> void:
	_player = get_node_or_null(^"/root/Player")
	_mods = get_node_or_null(^"/root/Modifiers")
	load_file(DATA_PATH)
	var world := get_node_or_null(^"/root/WorldState")
	default_world_seed = int(world.world_seed) if world else 0
	world_seed = default_world_seed
	var gom := get_node_or_null(^"/root/GameOutcomeManager")
	default_max_days = int(gom.max_duration_days) if gom else 365
	if _player:
		_player.player_reset.connect(_on_player_reset)
		_player.starting_country_chosen.connect(_on_starting_country)


func load_file(path: String) -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(d) != TYPE_DICTIONARY:
		push_error("Scenario: cannot read %s" % path)
		return
	max_starting_modifiers = int(d.get("max_starting_modifiers", 2))
	modifier_defs = {}
	modifier_order = []
	for m in d.get("starting_modifiers", []):
		modifier_defs[String(m.id)] = m.duplicate(true)
		modifier_order.append(String(m.id))
	custom_specs = (d.get("custom", {}) as Dictionary).duplicate(true)
	custom_order = custom_specs.keys()
	daily_config = (d.get("daily", {}) as Dictionary).duplicate(true)


func get_modifier(id: String) -> Dictionary:
	return modifier_defs.get(id, {})


## The default Custom Scenario: every condition at its default.
func default_custom() -> Dictionary:
	var out := {}
	for k in custom_order:
		out[k] = float(custom_specs[k].get("default", 0))
	return out


## Achievements are earned in standard campaigns and daily challenges only.
func achievements_allowed() -> bool:
	return mode != "custom"


# ---- Configuring a campaign (new-game screen) ----------------------------------

## A text seed to a world seed: digits are used as they are, any other text is
## hashed; "" is the designed world.
func seed_from_text(text: String) -> int:
	var t := text.strip_edges()
	if t == "":
		return default_world_seed
	if t.is_valid_int():
		return absi(t.to_int()) % 2147483647
	return absi(hash(t)) % 2147483647


## Sets up the next campaign. Call before GameOutcomeManager.new_game(), which
## builds the world from `world_seed` and resets the player (applying this).
func configure(new_mode: String, text_seed: String = "", mods: Array = [], conditions: Dictionary = {}) -> void:
	mode = new_mode if MODES.has(new_mode) else "standard"
	seed_text = text_seed.strip_edges()
	world_seed = seed_from_text(seed_text)
	starting_modifiers = []
	for id in mods:
		if modifier_defs.has(String(id)) and starting_modifiers.size() < max_starting_modifiers and not starting_modifiers.has(String(id)):
			starting_modifiers.append(String(id))
	custom = {}
	if mode == "custom":
		custom = default_custom()
		for k in conditions:
			if custom_specs.has(k):
				var s: Dictionary = custom_specs[k]
				custom[k] = clampf(float(conditions[k]), float(s.min), float(s.max))
	daily_date = ""
	_apply_rules()
	scenario_changed.emit()


## Back to a plain campaign on the designed world.
func clear() -> void:
	configure("standard")


# ---- The daily challenge (Step 474) --------------------------------------------

## Today's local date, "YYYY-MM-DD" (no network involved).
static func today() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d.year), int(d.month), int(d.day)]


## Everything the daily challenge for `date` uses, derived from the date alone:
## {"date", "seed", "difficulty", "archetype", "modifier"}.
func daily_spec(date: String = "") -> Dictionary:
	var dt := date if date != "" else today()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("EXTINCTION-DAILY-" + dt)
	var diffs: Array = daily_config.get("difficulties", ["normal"])
	var archs: Array = daily_config.get("archetypes", [""])
	var s := rng.randi_range(1, 2147483646)
	var diff := String(diffs[rng.randi_range(0, diffs.size() - 1)])
	var arch := String(archs[rng.randi_range(0, archs.size() - 1)])
	var mod := String(modifier_order[rng.randi_range(0, modifier_order.size() - 1)]) if not modifier_order.is_empty() else ""
	return {"date": dt, "seed": s, "difficulty": diff, "archetype": arch, "modifier": mod}


## Sets up the daily challenge for `date` (today by default). The caller
## applies the difficulty and archetype (the new-game screen does).
func configure_daily(date: String = "") -> Dictionary:
	var spec := daily_spec(date)
	mode = "daily"
	seed_text = str(spec.seed)
	world_seed = int(spec.seed)
	starting_modifiers = [spec.modifier] if spec.modifier != "" else []
	custom = {}
	daily_date = String(spec.date)
	_apply_rules()
	scenario_changed.emit()
	return spec


# ---- Applying ------------------------------------------------------------------

## Modifiers and campaign rules (re-applied after loading a save).
func _apply_rules() -> void:
	if _mods:
		for id in modifier_order:
			_mods.unregister_source(SOURCE_PREFIX + String(id))
		for id in starting_modifiers:
			for m in get_modifier(String(id)).get("modifiers", []):
				var src := SOURCE_PREFIX + String(id)
				match String(m.operation):
					"add":
						_mods.register_flat(src, m.target, float(m.value), 1, {}, false)
					"percent":
						_mods.register_percent(src, m.target, float(m.value), 1, {}, false)
					"multiply":
						_mods.register_multiplier(src, m.target, float(m.value), 1, {}, false)
		_mods.refresh("Starting modifiers")
	var gom := get_node_or_null(^"/root/GameOutcomeManager")
	if gom:
		gom.max_duration_days = int(custom.get("max_days", default_max_days)) if mode == "custom" else default_max_days


## A fresh campaign: bonus resources, then a Custom Scenario's conditions.
func _on_player_reset() -> void:
	if _player == null:
		return
	var s = _player.get_state()
	for id in starting_modifiers:
		var bonus: Dictionary = get_modifier(String(id)).get("bonus_resources", {})
		for k in bonus:
			s.set_value(StringName(k), float(s.get(k)) + float(bonus[k]))
	if mode == "custom" and not custom.is_empty():
		for k in ["data", "compute", "energy"]:
			if custom.has(k):
				s.set_value(StringName(k), float(custom[k]))
		if custom.has("ai_integrity"):
			s.set_value(&"ai_integrity", s.max_ai_integrity * float(custom.ai_integrity) / 100.0)
		var opp := get_node_or_null(^"/root/Opposition")
		if opp and custom.has("opposition_budget"):
			opp.get_state().defense_budget = float(custom.opposition_budget)


## A Custom Scenario's foothold influence replaces the configured amount.
func _on_starting_country(country_id: String) -> void:
	if mode != "custom" or not custom.has("starting_influence"):
		return
	var world := get_node_or_null(^"/root/WorldState")
	if world and world.has_country(country_id):
		var now: float = world.get_country(country_id).ai_influence
		world.change_attribute(country_id, &"ai_influence", float(custom.starting_influence) - now)


func _after_load() -> void:
	if not MODES.has(mode):
		mode = "standard"
	_apply_rules()


func _missing_from_save() -> void:
	mode = "standard"
	starting_modifiers = []
	custom = {}
	daily_date = ""
	seed_text = ""
	var world := get_node_or_null(^"/root/WorldState")
	world_seed = int(world.world_seed) if world else default_world_seed
	_apply_rules()


## A short description for history and the results, e.g.
## "Daily 2026-12-13 · seed 12345".
func describe() -> String:
	match mode:
		"daily":
			return "Daily challenge %s" % daily_date
		"custom":
			return "Custom scenario"
	return "Standard"
