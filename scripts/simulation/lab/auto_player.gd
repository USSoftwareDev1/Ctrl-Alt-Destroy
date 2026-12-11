extends RefCounted
## An automated player for the Simulation Laboratory (Phase 21, Steps 404–407).
## One generic player driven by a playstyle from data/lab/playstyles.json:
## Random (404), Economist (405), Aggressor (406), Guardian (407). It plays
## through the same game calls the interface uses (Upgrades.purchase,
## Abilities.use, EventManager.choose), so it can only do what is legal.
## Its randomness is seeded, so a campaign replays exactly from its seed.

const DATA_PATH := "res://data/lab/playstyles.json"

var style: Dictionary = {}
var rng := RandomNumberGenerator.new()
var purchases: Array = []        # [{"id", "hour", "day"}] in order
var ability_uses := {}           # ability id -> times used
var decisions := 0
var diag = null                  # sim_diagnostics.gd when diagnostics are on

var _root: Window
var _up: Node
var _ab: Node
var _ev: Node
var _player: Node
var _world: Node
var _clock: Node
var _mods: Node
var _offensive_unlocks := {}     # upgrade id -> true (required by an offensive ability)


static func load_styles() -> Array:
	var d = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH)) if FileAccess.file_exists(DATA_PATH) else null
	return d.get("playstyles", []) if typeof(d) == TYPE_DICTIONARY else []


static func get_style(id: String) -> Dictionary:
	for s in load_styles():
		if s.id == id:
			return s
	return {}


func _init(style_id: String, seed_value: int, root: Window = null) -> void:
	style = get_style(style_id)
	rng.seed = hash("auto:%s:%d" % [style_id, seed_value])
	_root = root if root else (Engine.get_main_loop() as SceneTree).root
	_up = _root.get_node("Upgrades")
	_ab = _root.get_node("Abilities")
	_ev = _root.get_node("EventManager")
	_player = _root.get_node("Player")
	_world = _root.get_node("WorldState")
	_clock = _root.get_node("SimClock")
	_mods = _root.get_node("Modifiers")
	for id in _ab.get_ids():
		var d = _ab.get_definition(id)
		if d.offensive and d.required_upgrade != "":
			_offensive_unlocks[d.required_upgrade] = true


func is_valid() -> bool:
	return not style.is_empty()


## A starting country: any country, chosen by the seeded randomness.
func choose_start() -> String:
	var ids: PackedStringArray = _world.get_country_ids()
	return ids[rng.randi_range(0, ids.size() - 1)]


## One simulated hour of decisions, before the clock advances.
func act() -> void:
	_resolve_decisions()
	var every := maxi(1, int(style.get("purchase_every_hours", 6)))
	if _clock.get_total_hours() % every == 0:
		_shop()
		_use_abilities()


func _resolve_decisions() -> void:
	var guard := 0
	while not _ev.get_current_choice().is_empty() and guard < 20:
		var c: Dictionary = _ev.get_current_choice()
		var d = _ev.get_definition(String(c.event))
		var order: Array = rank_options(d) if d else [0]
		for o in order:   # the preferred option first; one the game refuses (e.g. unaffordable) is skipped
			if _ev.choose(int(c.id), o):
				break
		decisions += 1
		guard += 1
	guard = 0
	while not _ev.get_current_popup().is_empty() and guard < 50:
		_ev.dismiss_popup(int(_ev.get_current_popup().id))
		guard += 1


## The options in the playstyle's order of preference.
func rank_options(d) -> Array:
	var idx: Array = range(d.options.size())
	if style.get("random", false):
		var first: int = rng.randi_range(0, idx.size() - 1)
		return [first] + idx.filter(func(i): return i != first)
	var scores := {}
	for i in idx:
		scores[i] = _option_score(d.options[i])
	idx.sort_custom(func(a, b): return scores[a] > scores[b] or (scores[a] == scores[b] and a < b))
	return idx


## The option the playstyle prefers.
func pick_option(d) -> int:
	return rank_options(d)[0] if d.options.size() > 0 else 0


## An event option's value to the playstyle: its weights on the resources
## and characteristics the option changes (Autonomy and Volatility count against).
func _option_score(o: Dictionary) -> float:
	var sc := 0.0
	for k in o.get("resources", {}):
		sc += float(style.weights.get(k, 0.5)) * float(o.resources[k]) * 0.1
	for k in o.get("personality", {}):
		var w := float(style.weights.get(k, 0.0))
		sc += w * float(o.personality[k]) * (-1.0 if k in ["autonomy", "volatility"] else 1.0) * 0.1
	return sc


## Legal, affordable upgrades now.
func legal_upgrades() -> Array:
	var data: float = _player.get_state().data
	var out := []
	for id in _up.get_ids():
		if _up.is_available(id) and not _up.is_maxed(id) and not _up.is_researching(id) and _up.get_cost(id) <= data:
			out.append(id)
	return out


func _shop() -> void:
	var legal := legal_upgrades()
	if legal.is_empty():
		return
	var choice := ""
	if style.get("random", false):
		choice = legal[rng.randi_range(0, legal.size() - 1)]
	else:
		var best := 0.0
		for id in legal:
			var sc := score_upgrade(id)
			if sc > best:
				best = sc
				choice = id
		if choice == "" and String(style.get("fallback", "")) == "cheapest":
			var cheapest := INF
			for id in legal:
				if score_upgrade(id) >= 0.0 and _up.get_cost(id) < cheapest:
					cheapest = _up.get_cost(id)
					choice = id
	if choice == "":
		return
	var price: float = _up.get_cost(choice)
	var before: Dictionary = diag.resources() if diag else {}
	var ok: bool = _up.purchase(choice)
	if diag:
		diag.check_purchase(choice, price, before, ok, true)
	if ok:
		purchases.append({"id": choice, "hour": _clock.get_total_hours(), "day": _clock.day})


## How much the playstyle wants an upgrade (0 = not at all).
func score_upgrade(id: String) -> float:
	var d = _up.get_definition(id)
	var w: Dictionary = style.get("weights", {}).duplicate()
	if _player.get_integrity_percent() < float(style.get("survival_below", 0)):
		for k in style.get("survival_weights", {}):
			w[k] = maxf(float(w.get(k, 0.0)), float(style.survival_weights[k]))
	var sc := 0.0
	for m in d.modifiers:
		var t := String(m.get("target", ""))
		if not w.has(t):
			continue
		var op := String(m.get("operation", ""))
		var v := float(m.get("value", 0.0))
		var size := absf(v - 1.0) * 100.0 if op == "multiply" else absf(v)
		var good: bool = _mods.is_beneficial(t, op, v) if _mods.has_method("is_beneficial") else true
		sc += float(w[t]) * size * (1.0 if good else -1.0)
	if _offensive_unlocks.has(id):
		sc += float(w.get("unlock_offensive", 0.0))
	if d.requires_endgame:
		sc += float(style.get("endgame_bonus", 0.0))
	return sc / maxf(1.0, _up.get_cost(id)) * 10.0 if sc > 0.0 else sc


func _use_abilities() -> void:
	var s = _player.get_state()
	for id in _ab.get_ids():
		var d = _ab.get_definition(id)
		var wanted := false
		if d.starts_final_directive or d.starts_ascension:
			wanted = true
		elif d.offensive and style.get("use_offensive", false):
			wanted = true
		elif float(d.resource_gains.get("ai_integrity", 0.0)) > 0.0 and _player.get_integrity_percent() < float(style.get("use_recovery_below", 0)):
			wanted = true
		if not wanted:
			continue
		var target := _pick_target(id, d)
		if target.is_empty():
			continue
		var costs: Dictionary = _ab.get_costs(id) if diag else {}
		var before: Dictionary = diag.resources() if diag else {}
		var ok: bool = _ab.use(id, target[0], target[1])
		if diag:
			diag.check_ability(id, costs, d.resource_gains, before, ok)
		if ok:
			ability_uses[id] = int(ability_uses.get(id, 0)) + 1


## [country, target] for a legal use, or [] if none.
func _pick_target(id: String, d) -> Array:
	if not d.needs_country():
		return ["", &""] if _ab.get_problems(id, "").is_empty() else []
	var ids: PackedStringArray = _world.get_country_ids()
	var start := rng.randi_range(0, ids.size() - 1)
	for i in ids.size():
		var c: String = ids[(start + i) % ids.size()]
		var t: Variant = &""
		if String(d.target_type) == "selected_sector":
			var secs: Array = _world.get_country(c).get_sector_ids()
			t = secs[rng.randi_range(0, secs.size() - 1)]
		if _ab.get_problems(id, c, t).is_empty():
			return [c, t]
	return []
