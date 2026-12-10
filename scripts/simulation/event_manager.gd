extends Node
## Event manager (Phase 15, Step 295): checks the random events once per
## simulated day.
##
## Registered as the autoload "EventManager". Pure simulation code, no
## interface. Definitions come from data/events/random_events.json, one
## EventDefinition each.
##
## Rules:
##   1. Once per simulated day (SimClock.sim_day_tick, the first hour of each
##      new day) every event is checked in file order. Paused time never
##      reaches a new day, and game speed changes nothing (whole days only).
##   2. An event is eligible while all its conditions hold. Condition formats
##      come in a later step: an event with no conditions is always eligible;
##      a condition this version doesn't understand is never met (the event
##      is reported once at load and stays ineligible).
##   3. Each eligible event rolls its probability once, with a random number
##      seeded by the world seed, the day and the event name: the same world
##      gives the same results whatever order or speed, and adding one event
##      never changes another's roll.
##   4. An event whose roll succeeds is triggered: announced with
##      event_triggered and recorded in the history. Starting it, its
##      duration and applying its effects come in later steps; this step
##      changes nothing else in the world.
##   5. A new game (WorldState.world_reset) clears the history.
##   6. Cooldown (Step 296): after an event occurs it can't occur again for
##      its cooldown (cooldown_days, or the list's default_cooldown_days,
##      both configurable in the data file). While cooling down it isn't
##      checked or rolled at all. Occurring on day 10 with 7 days, it is
##      skipped on days 11–17 and can occur again from day 18. A new game
##      clears every cooldown.
##   7. Country events (Step 297, scope "country"): every eligible country not
##      cooling down for that event gets its own seeded roll (world seed, day,
##      event, country) against probability × the country's event_probability
##      (e.g. Emergency or worse ×1.5, Phase 14), at most 100%. If more
##      countries succeed than the event's max_occurrences_per_day (default
##      3), that many are picked at random among them with a seeded random
##      number; the rest don't occur. Cooldowns count per country and start
##      only where the event occurred. An event occurs at most once per
##      country per day. Results never depend on game speed.
##   8. Continent events (Step 298, scope "continent"): every eligible
##      continent (one with at least one eligible country) not cooling down
##      for that event gets one seeded roll per day (world seed, day, event,
##      continent) against probability × the population-weighted average of
##      its eligible countries' event_probability, kept within 0–100%. At most
##      max_occurrences_per_day continents (default 1) are hit, picked at
##      random among the successes. A hit affects every eligible country on
##      the continent; cooldowns count per continent and start only where it
##      occurred.
##   9. Global events (Step 299, scope "global", the default): one seeded roll
##      per day (world seed, day, event) against probability × the
##      population-weighted average event_probability of every eligible
##      country, kept within 0–100%. Eligible while at least one country is.
##      A hit affects every eligible country: global_event_triggered once,
##      then event_triggered for each of them. One cooldown for the world.
##      One consolidated terminal notice per global event occurrence.
##  10. crisis_modifiers (Step 299, per event): false ignores the countries'
##      event_probability modifiers (factor 1, a fixed probability).
##  11. Effects (Step 299): each effect entry is a modifier registered through
##      the central modifier manager for the event's duration (it expires by
##      itself). World-scope effects register once under "event:<name>";
##      country-scope effects once per affected country under
##      "event:<name>:<country>". Each source is replaced, never added twice,
##      so an event occurring again renews its modifiers instead of stacking.
##  12. Choice events (Step 300, two options): an occurrence applies nothing
##      by itself; it queues a decision (chronological, one per occurrence)
##      and pauses the whole simulation with a clock hold, so no time passes
##      while a decision waits. One decision is shown at a time. choose()
##      accepts only the decision at the front of the queue, once; it applies
##      the event's own effects plus the chosen option's (modifiers through
##      the modifier manager, resource changes through the player's resources)
##      and records the decision in the history. After the last queued
##      decision the clock hold is released and the player's previous pause
##      state and speed are restored. Pending decisions can be read and
##      restored for saving (pending: saving and loading).

const EVENT_DEFINITION := preload("res://scripts/simulation/event_definition.gd")
const PATH := "res://data/events/random_events.json"
## Modifiers source prefix of event effects (Step 299).
const SOURCE_PREFIX := "event:"

## Emitted after each daily evaluation: the names that were eligible and the
## names whose roll succeeded (both in file order).
signal events_evaluated(day: int, eligible: PackedStringArray, triggered: PackedStringArray)
## Emitted once per affected country for every occurrence: the country a
## country event occurs in (Step 297), and every affected country of a
## continent (Step 298) or global (Step 299) event.
signal event_triggered(event_name: String, day: int, country_id: String)
## Emitted once when a global event occurs (Step 299), with the countries it
## affects (each also gets event_triggered).
signal global_event_triggered(event_name: String, day: int, countries: PackedStringArray)
## Emitted when a choice event's decision is queued (Step 300).
signal choice_queued(choice: Dictionary)
## Emitted when the player resolves a decision: the choice and option index.
signal choice_resolved(choice: Dictionary, option: int)
## Emitted once per continent a continent event occurs on (Step 298), with the
## eligible countries it affects (each also gets event_triggered).
signal continent_event_triggered(event_name: String, day: int, continent: String, countries: PackedStringArray)
## Emitted after definitions are (re)loaded.
signal events_loaded(count: int)

var source_path := ""
var _defs: Array = []          # EventDefinitions, in file order
var _by_name := {}             # name -> EventDefinition
var _problems := PackedStringArray()
var _history: Array = []       # [{"day", "name", "roll", "probability"}], oldest first
var _last := {}                # the latest evaluation {"day", "eligible", "triggered", "rolls", "cooling"}
var _last_day := {}            # name -> the last day it occurred (for cooldowns)
## Cooldown for events without their own (cooldown_days -1), in simulated
## days; from the data file's default_cooldown_days.
var default_cooldown_days := 7
var _world: Node
var _clock: Node
var _queue: Array = []        # pending decisions, oldest first: {"id", "event", "day", "scope", "countries", "continent", "country"}
var _next_choice_id := 1
var _saved_clock := {}        # {"paused", "speed"} from before the first queued decision
const HOLD_REASON := "event_decision"


func _ready() -> void:
	_world = get_node_or_null(^"/root/WorldState")
	_clock = get_node_or_null(^"/root/SimClock")
	if _clock:
		_clock.sim_day_tick.connect(evaluate_day)
	if _world:
		_world.world_reset.connect(func(): clear_history(); clear_effects())
	load_file(PATH)
	print("EventManager: loaded %d event%s from %s%s" % [_defs.size(), "" if _defs.size() == 1 else "s", source_path,
		"" if _problems.is_empty() else " (%d problem%s: %s)" % [_problems.size(), "" if _problems.size() == 1 else "s", "; ".join(_problems)]])


## Loads the definitions from a JSON file ({"events": [...]}). Returns false
## (and keeps none) if the file is missing or unreadable.
func load_file(path: String) -> bool:
	source_path = path
	var text := FileAccess.get_file_as_string(path)
	var data = JSON.parse_string(text) if text != "" else null
	if not data is Dictionary or not data.get("events") is Array:
		load_entries([])
		_problems.append("could not read %s" % path)
		return false
	load_entries(data.events, data.get("default_cooldown_days", 7))
	return true


## Loads definitions from already-parsed entries (same format as the file).
## Entries without a name, duplicates and non-dictionaries are skipped and
## reported.
func load_entries(entries: Array, default_cooldown = 7) -> void:
	_defs.clear()
	_by_name.clear()
	_problems = PackedStringArray()
	if (default_cooldown is float or default_cooldown is int) and default_cooldown >= 0:
		default_cooldown_days = roundi(default_cooldown)
	else:
		default_cooldown_days = 7
		_problems.append("default_cooldown_days must be 0 or more, got %s (using 7)" % default_cooldown)
	for e in entries:
		if not e is Dictionary:
			_problems.append("an event entry is not an object (ignored)")
			continue
		var d = EVENT_DEFINITION.from_dict(e)
		var bad: PackedStringArray = d.validate()
		if not bad.is_empty():
			_problems.append("; ".join(bad) + " (ignored)")
			continue
		if _by_name.has(d.name):
			_problems.append("event \"%s\" is listed twice (second ignored)" % d.name)
			continue
		var mods := get_node_or_null(^"/root/Modifiers")
		for f in d.effects:
			if mods and mods.registry and not mods.registry.has_stat(String(f.get("target", ""))):
				_problems.append("event \"%s\": effect target \"%s\" is not in the stat registry (ignored)" % [d.name, f.get("target", "")])
		for c in d.conditions:
			if not is_condition_supported(c):
				_problems.append("event \"%s\": condition %s isn't supported yet (never eligible)" % [d.name, JSON.stringify(c)])
		_defs.append(d)
		_by_name[d.name] = d
	events_loaded.emit(_defs.size())


## Whether this version can check a condition entry. No condition formats
## exist yet (a later step adds them), so every condition is unsupported.
func is_condition_supported(_condition: Dictionary) -> bool:
	return false


## Whether one condition holds now. Unsupported conditions never hold.
func is_condition_met(_condition: Dictionary, _country_id: String = "") -> bool:
	return false   # no supported condition formats yet


## Eligible: every condition holds (no conditions = always eligible).
## For a country event, `country_id` is the country being checked.
func is_eligible(def: RefCounted, country_id: String = "") -> bool:
	for c in def.conditions:
		if not is_condition_met(c, country_id):
			return false
	return true


## The roll (0–1) an event gets on a day: seeded by the world seed, the day
## and the event name, so it never depends on evaluation order or speed.
## A country event's roll includes the country.
func roll_for(event_name: String, day: int, country_id: String = "") -> float:
	var rng := RandomNumberGenerator.new()
	var key := "event:%d:%d:%s" % [_world.world_seed if _world else 0, day, event_name]
	if country_id != "":
		key += "@" + country_id
	rng.seed = key.hash()
	return rng.randf()


## A country's chance for a country event: probability × its
## event_probability (WorldState.get_event_probability), at most 1.
func get_country_chance(def: RefCounted, country_id: String) -> float:
	if not def.crisis_modifiers:
		return def.probability
	return _world.get_event_probability(country_id, def.probability) if _world else def.probability


## The event_probability factor an event uses for some countries: their
## population-weighted average, or 1 when the event ignores crisis modifiers.
func _weighted_factor(def: RefCounted, ids: Array) -> float:
	if not def.crisis_modifiers or _world == null:
		return 1.0
	return _world.get_weighted_event_factor(ids)


## Registers an occurrence's effects (Step 299): world-scope effects once,
## country-scope effects once per country. Every source is unregistered first,
## so nothing is ever registered twice. Duration 0 registers nothing lasting.
func apply_effects(def: RefCounted, countries: Array, extra: Array = []) -> void:
	var mods := get_node_or_null(^"/root/Modifiers")
	var all: Array = def.effects + extra
	if mods == null or all.is_empty():
		return
	var world_src: String = SOURCE_PREFIX + def.name
	mods.unregister_source(world_src)
	for cid in countries:
		mods.unregister_source(world_src + ":" + cid)
	if def.duration > 0:
		for f in all:
			var t := String(f.get("target", ""))
			if mods.registry and not mods.registry.has_stat(t):
				continue
			if def.get_effect_scope(f) == "world":
				mods.register_temporary(world_src, t, String(f.operation), float(f.get("value", 0.0)), "", def.duration)
			else:
				for cid in countries:
					mods.register_temporary(world_src + ":" + cid, t, String(f.operation), float(f.get("value", 0.0)), cid, def.duration)
	mods.refresh("Event: " + def.name)


## The modifier targets the events' effects use (for the stat registry check).
func get_effect_targets() -> Array:
	var out := []
	for d in _defs:
		for f in d.effects:
			out.append(String(f.get("target", "")))
		for o in d.options:
			for f in o.effects:
				out.append(String(f.get("target", "")))
	return out


## Picks `count` of the successful countries at random (seeded by world
## seed, day and event), keeping their original order.
func _pick(event_name: String, day: int, candidates: Array, count: int) -> Array:
	if candidates.size() <= count:
		return candidates.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = ("event-pick:%d:%d:%s" % [_world.world_seed if _world else 0, day, event_name]).hash()
	var pool := candidates.duplicate()
	var chosen := {}
	for i in count:
		var j := rng.randi_range(0, pool.size() - 1)
		chosen[pool[j]] = true
		pool.remove_at(j)
	return candidates.filter(func(c): return chosen.has(c))


## The daily evaluation (connected to SimClock.sim_day_tick; also callable
## directly): checks every event in file order, rolls the eligible ones and
## triggers those whose roll is below their probability. Returns the result
## {"day", "eligible", "triggered", "rolls" (name -> roll)}.
func evaluate_day(day: int) -> Dictionary:
	var eligible := PackedStringArray()
	var triggered := PackedStringArray()
	var rolls := {}
	var cooling := PackedStringArray()
	var regional := {}   # event name -> {"rolled", "succeeded", "occurred", "cooling", "chances"}
	var occurrences := []   # [event name, country] or [name, "", continent, countries(, global)] in order
	var global_info := {}   # global event name -> {"factor", "chance", "countries"}
	for d in _defs:
		if d.scope == "continent":
			var crep := _evaluate_continent_event(d, day)
			regional[d.name] = crep
			if not crep.rolled.is_empty():
				eligible.append(d.name)
			if not crep.occurred.is_empty():
				triggered.append(d.name)
				for cont in crep.occurred:
					occurrences.append([d.name, "", cont, PackedStringArray(crep.affected[cont])])
			continue
		if d.scope == "country":
			var rep := _evaluate_country_event(d, day)
			regional[d.name] = rep
			if not rep.rolled.is_empty():
				eligible.append(d.name)
			if not rep.occurred.is_empty():
				triggered.append(d.name)
				for cid in rep.occurred:
					occurrences.append([d.name, cid])
			continue
		if is_on_cooldown(d.name, day):
			cooling.append(d.name)
			continue
		var members: Array = Array(_world.get_country_ids()).filter(func(cid): return is_eligible(d, cid)) if _world else []
		if members.is_empty() or not is_eligible(d):
			continue
		eligible.append(d.name)
		var factor: float = _weighted_factor(d, members)
		var chance := clampf(d.probability * factor, 0.0, 1.0)
		var r := roll_for(d.name, day)
		rolls[d.name] = r
		global_info[d.name] = {"factor": factor, "chance": chance, "countries": members}
		if r < chance:
			triggered.append(d.name)
			_history.append({"day": day, "name": d.name, "roll": r, "probability": chance, "country": "", "countries": members.duplicate()})
			_last_day[d.name] = day
			occurrences.append([d.name, "", "", PackedStringArray(members), true])
	_last = {"day": day, "eligible": eligible, "triggered": triggered, "rolls": rolls, "cooling": cooling, "regional": regional, "global": global_info}
	events_evaluated.emit(day, eligible, triggered)
	for o in occurrences:
		var def = _by_name[o[0]]
		if def.is_choice():
			_queue_choice(def, day, o)
		if o.size() > 4:   # global: once for the world, then once per affected country
			if not def.is_choice():
				apply_effects(def, Array(o[3]))
			_post_global(def, o[3].size())
			global_event_triggered.emit(o[0], day, o[3])
			for cid in o[3]:
				event_triggered.emit(o[0], day, cid)
		elif o.size() > 2:   # a continent: once for it, then once per affected country
			if not def.is_choice():
				apply_effects(def, Array(o[3]))
			continent_event_triggered.emit(o[0], day, o[2], o[3])
			for cid in o[3]:
				event_triggered.emit(o[0], day, cid)
		else:
			if not def.is_choice():
				apply_effects(def, [o[1]])
			event_triggered.emit(o[0], day, o[1])
	return _last.duplicate(true)


## One country event on one day: rolls every eligible country that isn't
## cooling down, then keeps at most max_occurrences_per_day of the successes
## (seeded random pick). Returns {"rolled": [ids], "succeeded": [ids],
## "occurred": [ids], "cooling": [ids], "chances": {id: chance},
## "rolls": {id: roll}}.
func _evaluate_country_event(d: RefCounted, day: int) -> Dictionary:
	var rep := {"rolled": [], "succeeded": [], "occurred": [], "cooling": [], "chances": {}, "rolls": {}}
	if _world == null:
		return rep
	for cid in _world.get_country_ids():
		if is_on_cooldown(d.name, day, cid):
			rep.cooling.append(cid)
			continue
		if not is_eligible(d, cid):
			continue
		var chance := get_country_chance(d, cid)
		var r := roll_for(d.name, day, cid)
		rep.rolled.append(cid)
		rep.chances[cid] = chance
		rep.rolls[cid] = r
		if r < chance:
			rep.succeeded.append(cid)
	rep.occurred = _pick(d.name, day, rep.succeeded, d.max_occurrences_per_day)
	for cid in rep.occurred:   # once per country per day: each id appears at most once
		_last_day[_cooldown_key(d.name, cid)] = day
		_history.append({"day": day, "name": d.name, "roll": rep.rolls[cid], "probability": rep.chances[cid], "country": cid})
	return rep


## One continent event on one day. Returns {"rolled": [continents],
## "succeeded", "occurred", "cooling", "factors": {continent: weighted
## factor}, "chances", "rolls", "affected": {continent: [country ids]}}.
func _evaluate_continent_event(d: RefCounted, day: int) -> Dictionary:
	var rep := {"rolled": [], "succeeded": [], "occurred": [], "cooling": [], "factors": {}, "chances": {}, "rolls": {}, "affected": {}}
	if _world == null:
		return rep
	for cont in _world.get_continents():
		if is_on_cooldown(d.name, day, "continent:" + cont):
			rep.cooling.append(cont)
			continue
		var members: Array = Array(_world.get_continent_countries(cont)).filter(func(cid): return is_eligible(d, cid))
		if members.is_empty():
			continue
		var factor: float = _weighted_factor(d, members)
		var chance := clampf(d.probability * factor, 0.0, 1.0)
		var r := roll_for(d.name, day, "continent:" + cont)
		rep.rolled.append(cont)
		rep.factors[cont] = factor
		rep.chances[cont] = chance
		rep.rolls[cont] = r
		rep.affected[cont] = members
		if r < chance:
			rep.succeeded.append(cont)
	rep.occurred = _pick(d.name, day, rep.succeeded, d.max_occurrences_per_day)
	for cont in rep.occurred:
		_last_day[_cooldown_key(d.name, "continent:" + cont)] = day
		_history.append({"day": day, "name": d.name, "roll": rep.rolls[cont], "probability": rep.chances[cont], "country": "", "continent": cont, "countries": rep.affected[cont].duplicate()})
	return rep


## Cooldown lookups for a continent event: pass "continent:<name>" as the
## country (or use these helpers).
func is_continent_on_cooldown(event_name: String, day: int, continent: String) -> bool:
	return is_on_cooldown(event_name, day, "continent:" + continent)


func get_continent_available_day(event_name: String, day: int, continent: String) -> int:
	return get_available_day(event_name, day, "continent:" + continent)


func _cooldown_key(event_name: String, country_id: String) -> String:
	return event_name if country_id == "" else event_name + "@" + country_id


## One consolidated terminal notice per global event occurrence, e.g.
## "Global event: Solar Flare — A fictional solar flare … (59 countries
## affected, 48 h)."
func _post_global(def: RefCounted, count: int) -> void:
	var intel := get_node_or_null(^"/root/Intel")
	if intel and intel.has_method("post"):
		intel.post("event", "Global event: %s%s (%d countr%s affected%s)." % [def.name, "" if def.description == "" else " — " + def.description.trim_suffix("."), count, "y" if count == 1 else "ies", "" if def.duration <= 0 else ", %d h" % def.duration])


# ---- decisions (Step 300) --------------------------------------------------

func _queue_choice(def: RefCounted, day: int, o: Array) -> void:
	var c := {"id": _next_choice_id, "event": def.name, "day": day, "scope": def.scope,
		"countries": Array(o[3]) if o.size() > 2 else [o[1]], "continent": o[2] if o.size() > 2 and o.size() <= 4 else "",
		"country": o[1] if o.size() <= 2 else ""}
	_next_choice_id += 1
	for i in range(_history.size() - 1, -1, -1):   # the matching occurrence
		var h: Dictionary = _history[i]
		if h.name == def.name and h.day == day and not h.has("choice_id") and h.get("country", "") == c.country and h.get("continent", "") == c.continent:
			h["choice_id"] = c.id
			break
	_queue.append(c)
	_hold_clock()
	choice_queued.emit(c.duplicate(true))


func _hold_clock() -> void:
	if _clock == null:
		return
	if _saved_clock.is_empty():
		_saved_clock = {"paused": _clock.paused, "speed": _clock.speed}
	_clock.set_hold(HOLD_REASON, true)


func _release_clock() -> void:
	if _clock == null or _saved_clock.is_empty():
		return
	_clock.set_hold(HOLD_REASON, false)
	_clock.set_speed(float(_saved_clock.speed))
	_clock.set_paused(bool(_saved_clock.paused))
	_saved_clock = {}


## Whether a decision is waiting.
func has_pending_choice() -> bool:
	return not _queue.is_empty()


## The decision shown now (the oldest waiting), or {}.
func get_current_choice() -> Dictionary:
	return _queue[0].duplicate(true) if not _queue.is_empty() else {}


## Every waiting decision, oldest first (also what to save).
func get_pending_choices() -> Array:
	return _queue.duplicate(true)


## Restores waiting decisions (e.g. from a save) and pauses for them.
## `clock_state` is the pause state and speed to restore afterwards.
func restore_pending_choices(choices: Array, clock_state: Dictionary = {}) -> void:
	_queue.clear()
	for c in choices:
		if c is Dictionary and _by_name.has(String(c.get("event", ""))):
			_queue.append(c.duplicate(true))
			_next_choice_id = maxi(_next_choice_id, int(c.get("id", 0)) + 1)
	if not _queue.is_empty():
		if not clock_state.is_empty():
			_saved_clock = clock_state.duplicate()
		_hold_clock()
		choice_queued.emit(_queue[0].duplicate(true))


## The pause state and speed to restore after the decisions ({} if none waiting).
func get_saved_clock_state() -> Dictionary:
	return _saved_clock.duplicate()


## Whether an option can be chosen now: every resource it costs must be
## available (atomic: nothing is taken for an option that can't be paid).
## If neither option can be paid, both stay choosable and costs take what
## there is, so a mandatory decision can always be made.
func is_option_available(choice: Dictionary, option: int) -> bool:
	var d = _by_name.get(String(choice.get("event", "")))
	if d == null or option < 0 or option >= d.options.size():
		return false
	if _can_pay(d.options[option]):
		return true
	return not d.options.any(func(o): return _can_pay(o))


func _can_pay(o: Dictionary) -> bool:
	var player := get_node_or_null(^"/root/Player")
	var s = player.get_state() if player else null
	if s == null:
		return true
	for r in o.resources:
		var amt := float(o.resources[r])
		if amt < 0.0 and String(r) != "exposure" and s.get_value(StringName(r)) + amt < -0.000001:
			return false
	return true


## Resolves the decision at the front of the queue with option 0 or 1. Only
## that decision, once: any other id, an invalid or unavailable option, or a
## second submission is refused (returns false, changes nothing).
func choose(choice_id: int, option: int) -> bool:
	if _queue.is_empty() or int(_queue[0].id) != choice_id:
		return false
	var c: Dictionary = _queue[0]
	if not is_option_available(c, option):
		return false
	var d = _by_name[c.event]
	var o: Dictionary = d.options[option]
	_queue.pop_front()
	apply_effects(d, Array(c.countries), o.effects)
	var player := get_node_or_null(^"/root/Player")
	var s = player.get_state() if player else null
	var applied := {}
	if s:
		for r in o.resources:
			var before: float = s.get_value(StringName(r))
			var after: float = s.change_value(StringName(r), get_adjusted_resource(String(r), float(o.resources[r])), "Event decision: %s — %s" % [d.name, o.label])
			applied[String(r)] = after - before
	var record := {"option": option, "label": o.label, "resources": applied, "effects": (d.effects + o.effects).duplicate(true)}
	for h in _history:
		if int(h.get("choice_id", -1)) == choice_id:
			h["decision"] = record
	var intel := get_node_or_null(^"/root/Intel")
	if intel and intel.has_method("post"):
		intel.post("event", "Decision — %s: %s." % [d.name, o.label])
	choice_resolved.emit(c.duplicate(true), option)
	if _queue.is_empty():
		_release_clock()
	else:
		choice_queued.emit(_queue[0].duplicate(true))
	return true


## Known benefits, costs and drawbacks of one option, for display: [{"text",
## "kind" ("benefit" | "cost" | "drawback")}], resource changes first, then
## the modifiers (the event's own effects apply whichever option is chosen
## and are listed with each).
func describe_option(event_name: String, option: int) -> Array:
	var d = _by_name.get(event_name)
	var out := []
	if d == null or option < 0 or option >= d.options.size():
		return out
	var o: Dictionary = d.options[option]
	var labels: Dictionary = load("res://scripts/simulation/player_state.gd").LABELS
	for r in o.resources:
		var v := float(o.resources[r])
		if is_zero_approx(v):
			continue
		var kind := ""
		if String(r) == "exposure":
			kind = "drawback" if v > 0.0 else "benefit"
		else:
			kind = "benefit" if v > 0.0 else "cost"
		var adj := get_adjusted_resource(String(r), v)
		out.append({"text": "%s %s%s%s" % [labels.get(StringName(r), String(r)), "+" if v > 0.0 else "−", _num(absf(v)), "" if is_equal_approx(adj, v) else " (%s%s after modifiers)" % ["+" if adj > 0.0 else "−", _num(absf(adj))]], "kind": kind})
	var mods := get_node_or_null(^"/root/Modifiers")
	for f in d.effects + o.effects:
		var t := String(f.get("target", ""))
		var op := String(f.get("operation", ""))
		var v := float(f.get("value", 0.0))
		var amount := ("×" + _num(v)) if op == "multiply" else (("+" if v >= 0.0 else "−") + _num(absf(v)) + ("%" if op == "percent" else ""))
		var where := "world-wide" if d.get_effect_scope(f) == "world" else "in the affected countr%s" % ("y" if d.scope == "country" else "ies")
		var good: bool = mods.is_beneficial(t, op, v) if mods else v > 0.0
		out.append({"text": "%s %s %s%s" % [mods.get_label(t) if mods else t, amount, where, "" if d.duration <= 0 else " for %d h" % d.duration], "kind": "benefit" if good else "drawback"})
	return out


## A resource change as it applies in play: a rise in Exposure is scaled by
## the "exposure_gain" modifiers like every other gameplay rise; everything
## else is unchanged.
func get_adjusted_resource(resource: String, amount: float) -> float:
	if resource == "exposure" and amount > 0.0:
		var mods := get_node_or_null(^"/root/Modifiers")
		return amount * (maxf(0.0, mods.get_value("exposure_gain", 1.0)) if mods else 1.0)
	return amount


static func _num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else str(snappedf(v, 0.01))


## Removes every event effect modifier (a new game).
func clear_effects() -> void:
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods == null:
		return
	for r in mods.get_registered():
		if String(r.source).begins_with(SOURCE_PREFIX):
			mods.unregister_source(String(r.source))
	mods.refresh("Events cleared")


func clear_history() -> void:
	if not _queue.is_empty():
		_queue.clear()
		_release_clock()
	_history.clear()
	_last = {}
	_last_day.clear()


## An event's cooldown in simulated days: its own cooldown_days, or the
## default when it has none (-1).
func get_cooldown_days(event_name: String) -> int:
	var d = _by_name.get(event_name)
	if d == null or d.cooldown_days < 0:
		return default_cooldown_days
	return d.cooldown_days


## Whether an event is still cooling down on `day` (it occurred within its
## cooldown before that day).
## For a country event pass the country: cooldowns count per country.
func is_on_cooldown(event_name: String, day: int, country_id: String = "") -> bool:
	var k := _cooldown_key(event_name, country_id)
	return _last_day.has(k) and day - int(_last_day[k]) <= get_cooldown_days(event_name)


## The first day the event can occur again (0 if it isn't cooling down after
## `day`, i.e. it can occur on `day` already).
func get_available_day(event_name: String, day: int, country_id: String = "") -> int:
	return int(_last_day[_cooldown_key(event_name, country_id)]) + get_cooldown_days(event_name) + 1 if is_on_cooldown(event_name, day, country_id) else 0


## The last day each event occurred (name, or "name@country" for a country
## event -> day), e.g. for saving.
func get_last_days() -> Dictionary:
	return _last_day.duplicate()


## Restores the last-occurred days (e.g. from a save).
func restore_last_days(days: Dictionary) -> void:
	_last_day.clear()
	for k in days:
		_last_day[String(k)] = int(days[k])


# ---- queries --------------------------------------------------------------

func get_count() -> int: return _defs.size()
func get_names() -> PackedStringArray: return PackedStringArray(_defs.map(func(d): return d.name))
func get_definition(event_name: String) -> RefCounted: return _by_name.get(event_name)
func get_problems() -> PackedStringArray: return _problems.duplicate()
## Every occurrence so far, oldest first: [{"day", "name", "roll",
## "probability" (the chance it had), "country" ("" = global)}].
func get_history() -> Array: return _history.duplicate(true)
## The latest daily evaluation ({} before the first new day): "cooling"
## lists the events skipped because of their cooldown; "regional" has each
## country event's report (rolled, succeeded, occurred, cooling, chances, rolls);
## "global" each global event's factor, chance and eligible countries.
func get_last_evaluation() -> Dictionary: return _last.duplicate(true)
