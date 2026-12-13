extends Node
## The persistent achievement manager (Phase 24, Step 465), autoload
## "Achievements". Also keeps the campaign history (Step 471), the daily
## challenge records (Step 474) and decides what is unlocked (Steps 469–470).
##
## The profile lives in user://profile.json and survives every campaign:
##   achievements  id -> {"at": local date and time}
##   history       finished campaigns, newest first (capped)
##   wins          difficulty id -> number of wins
##   daily         date -> {"attempts", "best_score", "best_ending"}
##
## Achievements are data (data/meta/achievements.json), each a condition from
## a fixed vocabulary checked by generic code: live conditions as the game
## runs (first upgrade, five synergies, an anti-synergy, a rebellion...),
## ending conditions when the GameOutcomeManager declares an outcome. This
## manager only listens: it never changes the simulation. Custom scenarios
## record history but never unlock achievements.
##
## The per-campaign tracker (peak Exposure, whether an offensive ability was
## used) is saved with the game (optional system).

const DATA_PATH := "res://data/meta/achievements.json"
const PROFILE_PATH := "user://profile.json"
const HISTORY_LIMIT := 200
const WIN_KINDS := ["victory", "secret"]

## Phase 20 save contract (the campaign tracker only; the profile is separate).
const SAVE_FIELDS := ["campaign"]

signal achievement_unlocked(id: String)
signal history_recorded(record: Dictionary)
signal profile_changed()

var definitions := {}            # id -> definition
var order: Array = []
var unlock_rules := {}           # {"archetypes": {id: achievement}, "starting_modifiers": {...}}

var profile := {}
var campaign := {}               # {"peak_exposure", "offensive_used", "earned"}
## "" = memory only (tests).
var profile_path := PROFILE_PATH

var _player: Node
var _gom: Node


func _ready() -> void:
	if OS.get_cmdline_args().has("--script") and OS.get_environment("CAD_PROFILE") != "1":
		profile_path = ""
	load_file(DATA_PATH)
	load_profile()
	_new_campaign()
	_player = get_node_or_null(^"/root/Player")
	_gom = get_node_or_null(^"/root/GameOutcomeManager")
	if _player:
		_player.player_reset.connect(_new_campaign)
	var up := get_node_or_null(^"/root/Upgrades")
	if up:
		up.level_gained.connect(func(_i, _l, _r): _check_live(["first_upgrade", "categories_owned"]))
	var sy := get_node_or_null(^"/root/Synergies")
	if sy:
		sy.synergy_changed.connect(func(_i, on): if on: _check_live(["synergies_active"]))
	var an := get_node_or_null(^"/root/AntiSynergies")
	if an:
		an.conflict_changed.connect(func(_i, on): if on: _check_live(["anti_synergy_active"]))
	var ab := get_node_or_null(^"/root/Abilities")
	if ab:
		ab.ability_used.connect(_on_ability_used)
	var opp := get_node_or_null(^"/root/Opposition")
	if opp:
		opp.ability_effect_ended.connect(_on_opposition_effect_ended)
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): _on_tick())
	if _gom:
		_gom.outcome_declared.connect(_on_outcome)


func load_file(path: String) -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(d) != TYPE_DICTIONARY:
		push_error("Achievements: cannot read %s" % path)
		return
	definitions = {}
	order = []
	for a in d.get("achievements", []):
		definitions[String(a.id)] = a.duplicate(true)
		order.append(String(a.id))
	unlock_rules = (d.get("unlocks", {}) as Dictionary).duplicate(true)


# ---- Profile -----------------------------------------------------------------------

func load_profile() -> void:
	profile = {"achievements": {}, "history": [], "wins": {}, "daily": {}}
	if profile_path == "" or not FileAccess.file_exists(profile_path):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(profile_path))
	if typeof(d) != TYPE_DICTIONARY:
		push_warning("Achievements: profile unreadable, starting a fresh one")
		return
	for k in profile:
		if d.has(k) and typeof(d[k]) == typeof(profile[k]):
			profile[k] = d[k]


func save_profile() -> void:
	profile_changed.emit()
	if profile_path == "":
		return
	var f := FileAccess.open(profile_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(profile, "\t"))


## Wipes the profile (tests, and a future "reset profile" option).
func reset_profile() -> void:
	profile = {"achievements": {}, "history": [], "wins": {}, "daily": {}}
	save_profile()


func is_unlocked(id: String) -> bool:
	return (profile.achievements as Dictionary).has(id)


func unlocked_count() -> int:
	return (profile.achievements as Dictionary).size()


func unlocked_at(id: String) -> String:
	return String((profile.achievements as Dictionary).get(id, {}).get("at", ""))


func get_definition(id: String) -> Dictionary:
	return definitions.get(id, {})


## Unlocks an achievement (once). Refused in custom scenarios.
func unlock(id: String) -> bool:
	if not definitions.has(id) or is_unlocked(id) or not _allowed():
		return false
	profile.achievements[id] = {"at": _now()}
	(campaign.earned as Array).append(id)
	save_profile()
	var intel := get_node_or_null(^"/root/Intel")
	if intel and intel.has_method("post"):
		intel.post("achievement", "ACHIEVEMENT UNLOCKED: %s. %s" % [String(definitions[id].name), String(definitions[id].description)])
	achievement_unlocked.emit(id)
	return true


func _allowed() -> bool:
	var sc := get_node_or_null(^"/root/Scenario")
	return sc == null or sc.achievements_allowed()


# ---- Unlocks (Steps 469–470) -------------------------------------------------------

## The achievement an archetype or starting modifier needs ("" = none).
func requirement(kind: String, id: String) -> String:
	return String(unlock_rules.get(kind, {}).get(id, ""))


func is_archetype_unlocked(id: String) -> bool:
	var req := requirement("archetypes", id)
	return req == "" or is_unlocked(req)


func is_modifier_unlocked(id: String) -> bool:
	var req := requirement("starting_modifiers", id)
	return req == "" or is_unlocked(req)


# ---- The campaign tracker ----------------------------------------------------------

func _new_campaign() -> void:
	campaign = {"peak_exposure": 0.0, "offensive_used": false, "earned": []}


func _on_tick() -> void:
	if _player == null or (_gom and _gom.is_over()):
		return
	campaign.peak_exposure = maxf(float(campaign.peak_exposure), float(_player.get_state().exposure))
	_check_live(["rebellion"])


func _on_ability_used(id: String, _c: String, _s: StringName, _x: float) -> void:
	var ab := get_node_or_null(^"/root/Abilities")
	var d = ab.get_definition(id) if ab else null
	if d and bool(d.offensive):
		campaign.offensive_used = true


func _on_opposition_effect_ended(ability_id: String) -> void:
	if _gom and _gom.is_over():
		return
	for id in order:
		var w: Dictionary = definitions[id].get("when", {})
		if String(w.get("type", "")) == "survive_opposition_ability" and String(w.get("ability", "")) == ability_id:
			unlock(id)


## Checks the live conditions of the given types.
func _check_live(types: Array) -> void:
	for id in order:
		if is_unlocked(id):
			continue
		var w: Dictionary = definitions[id].get("when", {})
		if types.has(String(w.get("type", ""))) and live_condition_met(w):
			unlock(id)


func live_condition_met(w: Dictionary) -> bool:
	match String(w.get("type", "")):
		"first_upgrade":
			var up := get_node_or_null(^"/root/Upgrades")
			return up != null and not up.get_owned_ids().is_empty()
		"synergies_active":
			var sy := get_node_or_null(^"/root/Synergies")
			return sy != null and sy.get_active_ids().size() >= int(w.get("count", 5))
		"anti_synergy_active":
			var an := get_node_or_null(^"/root/AntiSynergies")
			return an != null and not an.get_active_ids().is_empty()
		"categories_owned":
			var cats := upgrade_categories(w.get("exclude", []))
			return not cats.is_empty() and owned_categories().size() >= cats.size() and cats.all(func(c): return owned_categories().has(c))
		"rebellion":
			var reb := get_node_or_null(^"/root/Rebellion")
			return reb != null and reb.is_rebelling()
	return false


## Every research category of the upgrade tree but the excluded ones.
func upgrade_categories(exclude: Array = []) -> Array:
	var out := []
	var up := get_node_or_null(^"/root/Upgrades")
	if up == null:
		return out
	for id in up.get_ids():
		var c := String(up.get_definition(id).category)
		if not out.has(c) and not exclude.has(c):
			out.append(c)
	return out


## Research categories the AI owns an upgrade in.
func owned_categories() -> Array:
	var out := []
	var up := get_node_or_null(^"/root/Upgrades")
	if up == null:
		return out
	for id in up.get_owned_ids():
		var c := String(up.get_definition(id).category)
		if not out.has(c):
			out.append(c)
	return out


# ---- The end of a campaign -----------------------------------------------------------

func _on_outcome(ending_id: String) -> void:
	var o: Dictionary = _gom.outcome if _gom else {}
	var kind := String(o.get("kind", ""))
	var won := WIN_KINDS.has(kind)
	var diff := _difficulty_id()
	if won and _allowed():
		profile.wins[diff] = int(profile.wins.get(diff, 0)) + 1
	for id in order:
		if not is_unlocked(id) and ending_condition_met(definitions[id].get("when", {}), ending_id, kind, won, diff, o):
			unlock(id)
	record_campaign(o)


func ending_condition_met(w: Dictionary, ending_id: String, kind: String, won: bool, diff: String, o: Dictionary) -> bool:
	match String(w.get("type", "")):
		"ending":
			return ending_id == String(w.get("ending", ""))
		"ending_kind":
			return kind == String(w.get("kind", ""))
		"win":
			return won
		"win_on_difficulty":
			return won and (w.get("difficulties", []) as Array).has(diff)
		"win_all_difficulties":
			return won and (w.get("difficulties", []) as Array).all(func(d): return int(profile.wins.get(String(d), 0)) > 0)
		"win_max_integrity":
			return won and _player != null and _player.get_integrity_percent() <= float(w.get("percent", 1))
		"win_max_peak_exposure":
			return won and float(campaign.peak_exposure) <= float(w.get("max", 30))
		"win_before_day":
			return won and int(o.get("day", 9999)) < int(w.get("day", 150))
		"win_without_offensive":
			return won and not bool(campaign.offensive_used)
		"win_max_categories":
			return won and owned_categories().size() <= int(w.get("max", 2))
		"lose_after_upgrade":
			var up := get_node_or_null(^"/root/Upgrades")
			return kind == "defeat" and up != null and up.get_level(String(w.get("upgrade", ""))) > 0
	return false


func _difficulty_id() -> String:
	var d := get_node_or_null(^"/root/Difficulty")
	return String(d.current_id) if d else ""


# ---- Campaign history (Step 471) and the daily challenge (Step 474) ------------------

## Records a finished campaign (newest first) and, for a daily challenge, the
## day's best result.
func record_campaign(o: Dictionary) -> Dictionary:
	var sc := get_node_or_null(^"/root/Scenario")
	var ar := get_node_or_null(^"/root/Archetypes")
	var intel := get_node_or_null(^"/root/Intel")
	var up := get_node_or_null(^"/root/Upgrades")
	var country := String(_player.starting_country_id) if _player else ""
	var arch = ar.get_current() if ar else null
	var rec := {
		"date": _now(), "ending": String(o.get("id", "")), "title": String(o.get("title", "")), "kind": String(o.get("kind", "")),
		"day": int(o.get("day", 0)), "score": int(o.get("score", 0)), "difficulty": _difficulty_id(),
		"archetype": String(arch.name) if arch else "", "archetype_id": String(ar.current_id) if ar else "",
		"mode": String(sc.mode) if sc else "standard", "seed": int(sc.world_seed) if sc else 0,
		"seed_text": String(sc.seed_text) if sc else "", "daily_date": String(sc.daily_date) if sc else "",
		"modifiers": (sc.starting_modifiers as Array).duplicate() if sc else [],
		"country": intel.country_name(country) if intel and country != "" else country,
		"upgrades": up.get_owned_ids().size() if up else 0,
		"achievements": (campaign.earned as Array).duplicate(),
	}
	(profile.history as Array).push_front(rec)
	while (profile.history as Array).size() > HISTORY_LIMIT:
		(profile.history as Array).pop_back()
	if rec.mode == "daily" and rec.daily_date != "":
		var day: Dictionary = profile.daily.get(rec.daily_date, {"attempts": 0, "best_score": -1, "best_ending": ""})
		day.attempts = int(day.attempts) + 1
		if rec.score > int(day.best_score):
			day.best_score = rec.score
			day.best_ending = rec.title
		profile.daily[rec.daily_date] = day
	save_profile()
	history_recorded.emit(rec)
	return rec


func get_history() -> Array:
	return (profile.history as Array).duplicate(true)


## The record for a daily challenge date: {"attempts", "best_score",
## "best_ending"} or {}.
func daily_record(date: String) -> Dictionary:
	return (profile.daily as Dictionary).get(date, {}).duplicate()


static func _now() -> String:
	return Time.get_datetime_string_from_system(false, true)


# ---- Saved games -------------------------------------------------------------------

func _after_load() -> void:
	if typeof(campaign) != TYPE_DICTIONARY or not campaign.has("peak_exposure"):
		_new_campaign()


func _missing_from_save() -> void:
	_new_campaign()
