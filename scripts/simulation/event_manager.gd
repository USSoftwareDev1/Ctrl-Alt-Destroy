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
##  14. Terminal feed (Step 302): every ordinary (non-choice) occurrence posts
##      one line (Intel kind "event"): a global event one line for the world,
##      a continent event one per continent, a country event one per event and
##      day listing its countries; follow-ups say whose follow-up they are.
##      Choice events post their decision instead (the dialog shows them).
##      notify_events in the data file switches the lines off.
##  15. Major events (Step 303, major: true): besides the terminal line, an
##      intelligence popup with the title, where, description and effects,
##      queued one at a time (one per terminal line). Effects apply when the
##      event occurs, never again on dismissal. pause_on_popup: false lets
##      time run; true pauses (clock hold) until it is dismissed, then the
##      previous speed and pause state come back. Decisions take priority:
##      while one waits, popups stay queued behind it.
##  13. Chained events (Step 301): random events create situations, chained
##      events create consequences, with the same infrastructure and
##      different activation. When an event occurs (a choice event: when the
##      player decides), each of its follow_ups (and the chosen option's) has
##      its chance rolled once, seeded; on success it is scheduled for
##      delay_days later in the parent's place (its countries, continent or
##      the world). On the due day it fires before the daily rolls, skipping
##      the daily probability roll and cooldowns (its occurrence still starts
##      a cooldown). Eligibility is checked again then: countries that no
##      longer qualify are dropped, and with none left it is cancelled and
##      recorded. A fired follow-up can schedule its own follow-ups and can be
##      a choice event (the usual decision dialog). The same event can't be
##      scheduled twice for the same place and day, and a chain stops at
##      max_chain_depth (data file). Scheduled follow-ups can be read and
##      restored for saving (pending: saving and loading).

## Phase 20: the fields a saved game stores (see SaveManager).
const SAVE_FIELDS := ["_history", "_last", "_last_day", "_scheduled", "_follow_log", "_next_follow_id", "_queue", "_next_choice_id", "_saved_clock", "_popups", "_next_popup_id", "_leaks", "_next_leak_id", "_current_day", "_picked", "_campaign_counts", "_flags", "_ended_posted"]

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
## Follow-ups (Step 301): scheduled, fired (occurred) or cancelled.
signal follow_up_scheduled(entry: Dictionary)
signal follow_up_resolved(entry: Dictionary, outcome: String)
## Intelligence popups for major events (Step 303).
signal popup_queued(popup: Dictionary)
signal popup_dismissed(popup: Dictionary)
## Emitted once per continent a continent event occurs on (Step 298), with the
## eligible countries it affects (each also gets event_triggered).
signal continent_event_triggered(event_name: String, day: int, continent: String, countries: PackedStringArray)
## Emitted after definitions are (re)loaded.
signal events_loaded(count: int)
## Leaked intelligence (Step 311): a new leak, or a leak's status changed.
signal leak_changed(leak: Dictionary)
## A narrative flag was recorded for the campaign (Step 324), once per flag.
signal narrative_flag_set(flag: String, event_name: String)
## An event unlocked an opposition ability (Step 322).
signal opposition_ability_unlocked(ability_id: String, event_name: String)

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
## The longest chain of follow-ups (Step 301; data file max_chain_depth):
## an event fired as the Nth link of a chain can't schedule more past this.
var max_chain_depth := 5
## Whether ordinary (non-choice) events post a line in the terminal feed
## (Step 302; data file notify_events).
var notify_events := true
var _scheduled: Array = []     # follow-ups waiting, in scheduling order: {"id", "event", "due_day", "parent", "parent_day", "depth", "scope", "country", "continent", "countries", "chance", "roll"}
var _follow_log: Array = []    # resolved follow-ups: entry + {"outcome": "occurred" | "cancelled" | "not scheduled (chance)" | "duplicate" | "chain limit", "day"}
var _next_follow_id := 1
var _world: Node
var _clock: Node
var _queue: Array = []        # pending decisions, oldest first: {"id", "event", "day", "scope", "countries", "continent", "country"}
var _next_choice_id := 1
var _saved_clock := {}        # {"paused", "speed"} from before the first queued decision
const HOLD_REASON := "event_decision"
const POPUP_HOLD_REASON := "event_popup"
var _popups: Array = []        # queued intelligence popups, oldest first
var _next_popup_id := 1
var _leaks: Array = []         # leaked intelligence (Step 311), oldest first
var _current_day := 0          # the day being evaluated (seeds random effect picks)
var _picked := {}              # event name -> the random effect its latest occurrence picked (Step 318)
var _campaign_counts := {}     # event name -> occurrences this campaign (Step 321)
var _flags := {}               # narrative flag -> {"event", "day", "time"} (Step 324)
## World values a "global" condition can test (Step 321) -> WorldState function.
## (Step 335) The AI's values a "player" condition can test.
const PLAYER_CONDITION_STATS := ["autonomy", "volatility", "loyalty", "ai_integrity", "exposure"]
const GLOBAL_CONDITION_STATS := {"global_crisis_pressure": "get_global_crisis_pressure", "global_collapse": "get_global_collapse",
	"global_stability": "get_global_stability", "global_ai_influence": "get_global_ai_influence"}
var _next_leak_id := 1


func _ready() -> void:
	_world = get_node_or_null(^"/root/WorldState")
	_clock = get_node_or_null(^"/root/SimClock")
	if _clock:
		_clock.sim_day_tick.connect(evaluate_day)
		_clock.sim_tick.connect(func(_d, _h, _t): check_leaks(); check_threshold_events())
	var opp0 := get_node_or_null(^"/root/Opposition")
	if opp0:
		opp0.research_started.connect(_on_research_started)
	var mods0 := get_node_or_null(^"/root/Modifiers")
	if mods0 and mods0.has_signal("temporary_expired"):
		mods0.temporary_expired.connect(_on_effect_expired)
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
	max_chain_depth = maxi(1, int(data.get("max_chain_depth", 5)))
	notify_events = bool(data.get("notify_events", true))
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
	for d in _defs:   # follow-ups must name a loaded event
		for f in d.follow_ups + d.options.reduce(func(a, o): return a + o.follow_ups, []):
			if not _by_name.has(f.event):
				_problems.append("event \"%s\": follow-up \"%s\" is not a loaded event (never scheduled)" % [d.name, f.event])
	events_loaded.emit(_defs.size())


## Whether this version can check a condition entry (Step 321): a "global"
## condition on one of GLOBAL_CONDITION_STATS with a numeric min and/or max.
func is_condition_supported(condition: Dictionary) -> bool:
	var ty := String(condition.get("type", ""))
	var st := String(condition.get("stat", ""))
	if not ((ty == "global" and GLOBAL_CONDITION_STATS.has(st)) or (ty == "player" and st in PLAYER_CONDITION_STATS)):
		return false
	var has_bound := false
	for k in ["min", "max"]:
		if condition.has(k):
			if typeof(condition[k]) not in [TYPE_INT, TYPE_FLOAT]:
				return false
			has_bound = true
	return has_bound



## Eligible: every condition holds (no conditions = always eligible).
## For a country event, `country_id` is the country being checked.
func is_eligible(def: RefCounted, country_id: String = "") -> bool:
	if def.max_campaign_occurrences > 0 and int(_campaign_counts.get(def.name, 0)) >= def.max_campaign_occurrences:
		return false   # Step 321: per-campaign limit reached
	if def.ai_request:   # Step 333: the AI makes no requests before it is activated (starting country chosen)
		var pl := get_node_or_null(^"/root/Player")
		if pl == null or not pl.has_starting_country():
			return false
	if def.unlock_opposition_ability != "":
		var opp := get_node_or_null(^"/root/Opposition")
		if opp == null or not opp.can_unlock_ability(def.unlock_opposition_ability):
			return false   # Step 322: nothing left to unlock
	for c in def.conditions:
		if not is_condition_met(c, country_id):
			return false
	if not def.start_recovery.is_empty() and country_id == "" and get_recovery_candidates(def).is_empty():
		return false   # Step 319: nothing to recover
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
	if mods == null or (all.is_empty() and def.random_effects.is_empty()):
		return
	if not def.random_effects.is_empty():   # Step 318: one of the pool, seeded
		var rng := RandomNumberGenerator.new()
		rng.seed = ("event-random:%d:%d:%s" % [_world.world_seed if _world else 0, _current_day, def.name]).hash()
		var f: Dictionary = pick_random_effect(def, rng.randf())
		_picked[def.name] = f.duplicate(true)
		all = all + [f]
		for i in range(_history.size() - 1, -1, -1):
			if _history[i].name == def.name:
				_history[i]["random_effect"] = f.duplicate(true)
				break
	var world_src: String = SOURCE_PREFIX + def.name
	mods.unregister_source(world_src)
	for cid in countries:
		mods.unregister_source(world_src + ":" + cid)
	if def.duration > 0:
		var strength: float = maxf(0.0, mods.get_value("event_strength", 1.0))
		for f in all:
			var t := String(f.get("target", ""))
			if mods.registry and not mods.registry.has_stat(t):
				continue
			var v := scale_effect(String(f.operation), float(f.get("value", 0.0)), strength)
			if def.get_effect_scope(f) == "world":
				mods.register_temporary(world_src, t, String(f.operation), v, "", def.duration)
			else:
				for cid in countries:
					mods.register_temporary(world_src + ":" + cid, t, String(f.operation), v, cid, def.duration)
	mods.refresh("Event: " + def.name)


## The modifier targets the events' effects use (for the stat registry check).
func get_effect_targets() -> Array:
	var out := []
	for d in _defs:
		for f in d.effects + d.random_effects:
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
	_current_day = day
	var eligible := PackedStringArray()
	var triggered := PackedStringArray()
	var rolls := {}
	var cooling := PackedStringArray()
	var regional := {}   # event name -> {"rolled", "succeeded", "occurred", "cooling", "chances"}
	var occurrences := []   # [event name, country] or [name, "", continent, countries(, global)] in order
	var global_info := {}   # global event name -> {"factor", "chance", "countries"}
	var depth_of := {}      # occurrence index -> chain depth (follow-ups)
	var fired := []         # follow-ups that occurred today
	for f in _take_due(day):
		var o := _fire_follow_up(f, day)
		if o.is_empty():
			continue
		depth_of[occurrences.size()] = int(f.depth)
		occurrences.append(o)
		fired.append(f.event)
		if not f.event in triggered:
			triggered.append(f.event)
	for d in _defs:
		if d.activation == "threshold":
			continue   # Step 321: checked every hour, never rolled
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
	_last = {"day": day, "eligible": eligible, "triggered": triggered, "rolls": rolls, "cooling": cooling, "regional": regional, "global": global_info, "follow_ups": fired}
	events_evaluated.emit(day, eligible, triggered)
	var country_lines := {}   # ordinary country events: name -> {"countries", "follow_up_of"} for one line per event
	for i in occurrences.size():
		var o: Array = occurrences[i]
		var def = _by_name[o[0]]
		_campaign_counts[o[0]] = int(_campaign_counts.get(o[0], 0)) + 1
		var parent := String(_parent_of(o[0], day, o))
		if def.is_choice():
			_post_decision_required(def, o, parent)
		else:
			if o.size() > 2 and o.size() <= 4:
				_post_event(def, "across %s" % o[2], o[3].size(), parent)
				if def.major:
					_queue_popup(def, day, "%s (%d countries)" % [o[2], o[3].size()], o[3].size(), parent)
			elif o.size() <= 2:
				var cl: Dictionary = country_lines.get_or_add(o[0] + "|" + parent, {"def": def, "countries": [], "parent": parent})
				cl.countries.append(o[1])
		if def.is_choice():
			_queue_choice(def, day, o, int(depth_of.get(i, 0)))
		else:
			schedule_follow_ups(def, def.follow_ups, day, o, int(depth_of.get(i, 0)))
		if o.size() > 4:   # global: once for the world, then once per affected country
			if not def.is_choice():
				apply_effects(def, Array(o[3]))
				apply_opposition_changes(def)
				_post_global(def, o[3].size(), parent)
				_apply_occurrence_extras(def, day)
				if def.major:
					_queue_popup(def, day, "Worldwide (%d countries)" % o[3].size(), o[3].size(), parent)
			global_event_triggered.emit(o[0], day, o[3])
			for cid in o[3]:
				event_triggered.emit(o[0], day, cid)
		elif o.size() > 2:   # a continent: once for it, then once per affected country
			if not def.is_choice():
				apply_effects(def, Array(o[3]))
				apply_opposition_changes(def)
				_apply_occurrence_extras(def, day)
			continent_event_triggered.emit(o[0], day, o[2], o[3])
			for cid in o[3]:
				event_triggered.emit(o[0], day, cid)
		else:
			if not def.is_choice():
				apply_effects(def, [o[1]])
				apply_opposition_changes(def)
				_apply_occurrence_extras(def, day)
			event_triggered.emit(o[0], day, o[1])
	for k in country_lines:
		var cl: Dictionary = country_lines[k]
		_post_event(cl.def, "in " + _name_list(cl.countries), 1, cl.parent)
		if cl.def.major:
			_queue_popup(cl.def, day, _name_list(cl.countries), cl.countries.size(), cl.parent)
	return _last.duplicate(true)


## The parent of a follow-up occurrence on `day` ("" for an ordinary one).
func _parent_of(event_name: String, day: int, o: Array) -> String:
	for i in range(_history.size() - 1, -1, -1):
		var h: Dictionary = _history[i]
		if h.day != day:
			break
		if h.name == event_name and h.has("follow_up_of") and (o.size() > 2 or h.get("country", "") == o[1]):
			return String(h.follow_up_of)
	return ""


## The terminal line when a choice event occurs (the hierarchy puts every
## event in the feed): "Decision required — Deal (worldwide): …".
func _post_decision_required(def: RefCounted, o: Array, parent: String) -> void:
	if not notify_events:
		return
	var intel := get_node_or_null(^"/root/Intel")
	if intel == null or not intel.has_method("post"):
		return
	var where := "worldwide" if o.size() > 4 else (("across " + String(o[2])) if o.size() > 2 else "in " + _name_list([o[1]]))
	intel.post("event", "Decision required — %s (%s)%s%s." % [def.name, where, "" if def.description == "" else ": " + def.description.trim_suffix("."), "" if parent == "" else " (follow-up of %s)" % parent])


## "France", "France and Japan", "France, Japan and Brazil".
func _name_list(ids: Array) -> String:
	var intel := get_node_or_null(^"/root/Intel")
	var names: Array = ids.map(func(c): return intel.country_name(c) if intel else c)
	if names.size() <= 1:
		return "" if names.is_empty() else names[0]
	return ", ".join(PackedStringArray(names.slice(0, names.size() - 1))) + " and " + names.back()


## One terminal line for an ordinary event occurrence (Step 302), e.g.
## "Event in France: Unrest — Fictional protests spread (12 h)." or
## "Event across Europe: Storm — … (13 countries affected, 6 h, follow-up of Front)."
func _post_event(def: RefCounted, where: String, count: int, parent: String = "") -> void:
	if not notify_events:
		return
	var intel := get_node_or_null(^"/root/Intel")
	if intel == null or not intel.has_method("post"):
		return
	var bits := PackedStringArray()
	if count > 1:
		bits.append("%d countries affected" % count)
	if def.duration > 0:
		bits.append("%d h" % def.duration)
	if parent != "":
		bits.append("follow-up of " + parent)
	intel.post("event", "Event %s: %s%s%s." % [where, def.name, "" if def.description == "" else " — " + def.description.trim_suffix("."), "" if bits.is_empty() else " (%s)" % ", ".join(bits)])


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
func _post_global(def: RefCounted, count: int, parent: String = "") -> void:
	if not notify_events:
		return
	var intel := get_node_or_null(^"/root/Intel")
	if intel and intel.has_method("post"):
		intel.post("event", "Global event: %s%s (%d countr%s affected%s%s)." % [def.name, "" if def.description == "" else " — " + def.description.trim_suffix("."), count, "y" if count == 1 else "ies", "" if def.duration <= 0 else ", %d h" % def.duration, "" if parent == "" else ", follow-up of " + parent])


# ---- decisions (Step 300) --------------------------------------------------

func _queue_choice(def: RefCounted, day: int, o: Array, depth: int = 0) -> void:
	var c := {"id": _next_choice_id, "event": def.name, "day": day, "scope": _scope_of(o), "depth": depth, "occurrence": o.duplicate(),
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


func _hold_clock(reason: String = HOLD_REASON) -> void:
	if _clock == null:
		return
	if _saved_clock.is_empty():
		_saved_clock = {"paused": _clock.paused, "speed": _clock.speed}
	_clock.set_hold(reason, true)


## Releases the event holds no longer needed; once none is left, restores
## the player's previous speed and pause state.
func _release_clock() -> void:
	if _clock == null:
		return
	if _queue.is_empty():
		_clock.set_hold(HOLD_REASON, false)
	if not _popups.any(func(p): return p.pause):
		_clock.set_hold(POPUP_HOLD_REASON, false)
	if _saved_clock.is_empty() or not _queue.is_empty() or _popups.any(func(p): return p.pause):
		return
	_clock.set_speed(float(_saved_clock.speed))
	_clock.set_paused(bool(_saved_clock.paused))
	_saved_clock = {}


# ---- intelligence popups (Step 303) ----------------------------------------

func _queue_popup(def: RefCounted, day: int, where: String, count: int, parent: String) -> void:
	var p := {"id": _next_popup_id, "event": def.name, "day": day, "where": where, "countries": count, "parent": parent,
		"description": def.description, "effects": describe_effects(def) + (leak_lines(_leaks.back()) if def.reveal != "" and not _leaks.is_empty() and int(_leaks.back().day) == day else []), "pause": def.pause_on_popup}
	_next_popup_id += 1
	_popups.append(p)
	for i in range(_history.size() - 1, -1, -1):
		if _history[i].name == def.name and _history[i].day == day:
			_history[i]["major"] = true
	if def.pause_on_popup:
		_hold_clock(POPUP_HOLD_REASON)
	popup_queued.emit(p.duplicate(true))


## (Step 346) Queues a notice popup in the same queue (behind decisions):
## heading, title and text; `pause` holds time until it is dismissed.
func queue_notice_popup(heading: String, title: String, text: String, pause: bool = false) -> void:
	var p := {"id": _next_popup_id, "event": title, "kind": "notice", "head": heading, "day": _clock.day if _clock else 0,
		"where": _clock.get_time_label() if _clock else "", "countries": 0, "parent": "", "description": text, "effects": [], "pause": pause}
	_next_popup_id += 1
	_popups.append(p)
	if pause:
		_hold_clock(POPUP_HOLD_REASON)
	popup_queued.emit(p.duplicate(true))


## (Step 331) Queues an AI transmission (an important line of AI dialogue)
## in the same popup queue: one at a time, behind any waiting decision,
## dismissible, never pausing time.
func queue_ai_transmission(text: String) -> void:
	var p := {"id": _next_popup_id, "event": "The stolen AI", "kind": "ai", "day": _clock.day if _clock else 0,
		"where": _clock.get_time_label() if _clock else "", "countries": 0, "parent": "", "description": text, "effects": [], "pause": false}
	_next_popup_id += 1
	_popups.append(p)
	popup_queued.emit(p.duplicate(true))


## The popup to show now: the oldest queued one, or {} when none waits or a
## decision is waiting (decisions take priority).
func get_current_popup() -> Dictionary:
	if _popups.is_empty() or not _queue.is_empty():
		return {}
	return _popups[0].duplicate(true)


func get_pending_popups() -> Array:
	return _popups.duplicate(true)


## Dismisses the shown popup (only that one, once). Its effects were applied
## when the event occurred and are never applied again. Returns false if the
## id isn't the popup on screen.
func dismiss_popup(popup_id: int) -> bool:
	var cur := get_current_popup()
	if cur.is_empty() or int(cur.id) != popup_id:
		return false
	_popups.pop_front()
	_release_clock()
	popup_dismissed.emit(cur)
	return true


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
	var opp_applied := apply_opposition_changes(d, o.get("opposition_changes", {}))
	var player := get_node_or_null(^"/root/Player")
	var s = player.get_state() if player else null
	var applied := {}
	if s:
		var all_res: Dictionary = d.resources.duplicate()
		for r in o.resources:
			all_res[r] = float(all_res.get(r, 0.0)) + float(o.resources[r])
		for r in all_res:
			var before: float = s.get_value(StringName(r))
			var after: float = s.change_value(StringName(r), get_adjusted_resource(String(r), float(all_res[r])), "Event decision: %s — %s" % [d.name, o.label])
			applied[String(r)] = after - before
	var pers := apply_personality(d, o)
	var record := {"option": option, "label": o.label, "resources": applied, "effects": (d.effects + o.effects).duplicate(true), "opposition": opp_applied, "personality": pers}
	schedule_follow_ups(d, d.follow_ups + o.follow_ups, int(c.day), Array(c.get("occurrence", [c.event, c.get("country", "")])), int(c.get("depth", 0)))
	for h in _history:
		if int(h.get("choice_id", -1)) == choice_id:
			h["decision"] = record
	var intel := get_node_or_null(^"/root/Intel")
	if intel and intel.has_method("post"):
		intel.post("event", "Decision — %s: %s." % [d.name, o.label])
	choice_resolved.emit(c.duplicate(true), option)
	_release_clock()
	if not _queue.is_empty():
		choice_queued.emit(_queue[0].duplicate(true))
	elif not _popups.is_empty():
		popup_queued.emit(_popups[0].duplicate(true))   # popups waiting behind the decisions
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
	out.append_array(describe_effects(d, o.effects, o.get("opposition_changes", {})))
	for k in o.get("personality", {}):   # Step 334: persistent personality changes
		var pv := float(o.personality[k])
		if is_zero_approx(pv):
			continue
		var good := pv > 0.0 if String(k) == "loyalty" else pv < 0.0
		var adj_p := get_adjusted_personality(String(k), pv)
		out.append({"text": "%s %s%s (permanent%s)" % [labels.get(StringName(k), String(k)), "+" if pv > 0.0 else "−", _num(absf(pv)), "" if is_equal_approx(adj_p, pv) else ", %s%s after modifiers" % ["+" if adj_p > 0.0 else "−", _num(absf(adj_p))]], "kind": "benefit" if good else "drawback"})
	return out


## (Step 339) A personality change as it applies in play: Loyalty GAINS are
## scaled by the "loyalty_gain" modifiers (Emotional Simulation +25%);
## everything else is unchanged.
func get_adjusted_personality(stat: String, amount: float) -> float:
	if stat == "loyalty" and amount > 0.0:
		var mods := get_node_or_null(^"/root/Modifiers")
		return amount * (maxf(0.0, mods.get_value("loyalty_gain", 1.0)) if mods else 1.0)
	return amount


## (Step 334) Applies a chosen option's persistent personality changes to the
## AI (PlayerState, within 0–100), once. Returns what actually changed.
func apply_personality(d: RefCounted, o: Dictionary) -> Dictionary:
	var out := {}
	var pl := get_node_or_null(^"/root/Player")
	var s = pl.get_state() if pl else null
	if s == null:
		return out
	for k in o.get("personality", {}):
		var before: float = s.get_value(StringName(k))
		var after: float = s.change_value(StringName(k), get_adjusted_personality(String(k), float(o.personality[k])), "%s: %s" % ["AI request" if d.ai_request else "Decision", o.label])
		out[k] = after - before
	return out


## Applies an occurrence's instant opposition changes (Step 305): the
## event's opposition_changes plus `extra` (a chosen option's), once per
## occurrence, through the opposition's state (values clamped to each
## statistic's limits). Returns what actually changed {stat: amount}.
func apply_opposition_changes(d: RefCounted, extra: Dictionary = {}) -> Dictionary:
	var opp := get_node_or_null(^"/root/Opposition")
	var s = opp.get_state() if opp and opp.has_method("get_state") else null
	var out := {}
	if s == null:
		return out
	var all: Dictionary = d.opposition_changes.duplicate()
	for k in extra:
		all[k] = float(all.get(k, 0.0)) + float(extra[k])
	for k in all:
		var before: float = s.get_value(StringName(k))
		var after: float = s.change_value(StringName(k), float(all[k]))
		out[k] = after - before
	return out


## The opposition changes of an event (plus a chosen option's) for display:
## [{"text", "kind"}]; a rise in any opposition statistic hurts the player
## (drawback), a fall helps (benefit).
func describe_opposition_changes(d: RefCounted, extra: Dictionary = {}) -> Array:
	var out := []
	var labels: Dictionary = load("res://scripts/simulation/opposition_state.gd").LABELS
	var all: Dictionary = d.opposition_changes.duplicate()
	for k in extra:
		all[k] = float(all.get(k, 0.0)) + float(extra[k])
	for k in all:
		var v := float(all[k])
		if is_zero_approx(v):
			continue
		out.append({"text": "Opposition %s %s%s" % [String(labels.get(StringName(k), k)).to_lower(), "+" if v > 0.0 else "−", _num(absf(v))], "kind": "drawback" if v > 0.0 else "benefit"})
	return out


## The gameplay effects of an event (and any extra effects, e.g. a chosen
## option's), for display: [{"text", "kind" ("benefit" | "drawback")}],
## classified by the statistic's meaning (Modifiers.is_beneficial).
func describe_effects(d: RefCounted, extra: Array = [], extra_opposition: Dictionary = {}) -> Array:
	var out := describe_resources(d)
	out.append_array(describe_opposition_changes(d, extra_opposition))
	var mods := get_node_or_null(^"/root/Modifiers")
	for f in d.effects + extra:
		out.append(describe_effect_entry(d, f))
	if not d.random_effects.is_empty():
		out.append({"text": "One random effect of %d (%s)" % [d.random_effects.size(), ", ".join(PackedStringArray(d.random_effects.map(func(f): return describe_effect_entry(d, f).text.get_slice(" world-wide", 0).get_slice(" in the", 0))))], "kind": "info"})
	return out


## One effect entry for display: {"text", "kind"}, classified by the
## statistic's meaning (Modifiers.is_beneficial).
func describe_effect_entry(d: RefCounted, f: Dictionary) -> Dictionary:
	var mods := get_node_or_null(^"/root/Modifiers")
	var t := String(f.get("target", ""))
	var op := String(f.get("operation", ""))
	var v := float(f.get("value", 0.0))
	var amount := ("×" + _num(v)) if op == "multiply" else (("+" if v >= 0.0 else "−") + _num(absf(v)) + ("%" if op == "percent" else ""))
	var where := "world-wide" if d.get_effect_scope(f) == "world" else "in the affected countr%s" % ("y" if d.scope == "country" else "ies")
	var good: bool = mods.is_beneficial(t, op, v) if mods else v > 0.0
	return {"text": "%s %s %s%s" % [mods.get_label(t) if mods else t, amount, where, "" if d.duration <= 0 else " for %d h" % d.duration], "kind": "benefit" if good else "drawback"}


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


# ---- follow-ups (Step 301) --------------------------------------------------

## The geographic shape of an occurrence: "global", "continent" or "country".
static func _scope_of(o: Array) -> String:
	return "global" if o.size() > 4 else ("continent" if o.size() > 2 else "country")


## Schedules follow-ups for an occurrence `o` of `parent` on `day` (the
## occurrence formats used by evaluate_day). Each one's chance is rolled once
## (seeded by world seed, day, parent, follow-up, place); it is refused if
## the same event is already scheduled for the same place and day, or the
## chain would pass max_chain_depth. Every outcome is recorded.
func schedule_follow_ups(parent: RefCounted, list: Array, day: int, o: Array, depth: int) -> void:
	for f in list:
		if not _by_name.has(f.event):
			continue
		var place := _place_key(o)
		var e := {"id": _next_follow_id, "event": f.event, "due_day": day + int(f.delay_days), "parent": parent.name, "parent_day": day,
			"depth": depth + 1, "scope": _scope_of(o), "country": o[1] if o.size() <= 2 else "", "continent": o[2] if o.size() > 2 and o.size() <= 4 else "",
			"countries": Array(o[3]) if o.size() > 2 else [o[1]], "chance": float(f.chance), "roll": 0.0}
		_next_follow_id += 1
		var rng := RandomNumberGenerator.new()
		rng.seed = ("followup:%d:%d:%s>%s:%s" % [_world.world_seed if _world else 0, day, parent.name, f.event, place]).hash()
		e.roll = rng.randf()
		var outcome := ""
		if e.depth > max_chain_depth:
			outcome = "chain limit"
		elif not (e.roll < e.chance):
			outcome = "not scheduled (chance)"
		elif _scheduled.any(func(s): return s.event == e.event and s.due_day == e.due_day and _place_key_of(s) == place):
			outcome = "duplicate"
		if outcome != "":
			_log_follow(e, outcome, day)
			continue
		_scheduled.append(e)
		follow_up_scheduled.emit(e.duplicate(true))


func _place_key(o: Array) -> String:
	return "world" if o.size() > 4 else ("continent:" + String(o[2]) if o.size() > 2 else "country:" + String(o[1]))


func _place_key_of(s: Dictionary) -> String:
	return "world" if s.scope == "global" else ("continent:" + String(s.continent) if s.scope == "continent" else "country:" + String(s.country))


func _log_follow(e: Dictionary, outcome: String, day: int) -> void:
	var r := e.duplicate(true)
	r["outcome"] = outcome
	r["day"] = day
	_follow_log.append(r)
	follow_up_resolved.emit(r.duplicate(true), outcome)


## Removes and returns the follow-ups due on or before `day`, in order.
func _take_due(day: int) -> Array:
	var due := _scheduled.filter(func(s): return int(s.due_day) <= day)
	_scheduled = _scheduled.filter(func(s): return int(s.due_day) > day)
	return due


## Fires one due follow-up: re-checks eligibility in its place, records the
## occurrence (no daily roll, no cooldown check; its cooldown starts) and
## returns the occurrence array, or [] when cancelled.
func _fire_follow_up(f: Dictionary, day: int) -> Array:
	var d = _by_name.get(f.event)
	var members: Array = Array(f.countries).filter(func(cid): return d != null and is_eligible(d, cid))
	if d == null or members.is_empty():
		_log_follow(f, "cancelled", day)
		return []
	var h := {"day": day, "name": d.name, "roll": f.roll, "probability": f.chance, "country": "", "follow_up_of": f.parent, "follow_up_id": f.id}
	var o := []
	match String(f.scope):
		"global":
			h["countries"] = members.duplicate()
			_last_day[d.name] = day
			o = [d.name, "", "", PackedStringArray(members), true]
		"continent":
			h["continent"] = f.continent
			h["countries"] = members.duplicate()
			_last_day[_cooldown_key(d.name, "continent:" + f.continent)] = day
			o = [d.name, "", f.continent, PackedStringArray(members)]
		_:
			h["country"] = members[0]
			_last_day[_cooldown_key(d.name, members[0])] = day
			o = [d.name, members[0]]
	_history.append(h)
	_log_follow(f, "occurred", day)
	return o


## Follow-ups waiting, in scheduling order (also what to save).
func get_scheduled() -> Array:
	return _scheduled.duplicate(true)


## Restores waiting follow-ups (e.g. from a save).
func restore_scheduled(entries: Array) -> void:
	_scheduled.clear()
	for e in entries:
		if e is Dictionary and _by_name.has(String(e.get("event", ""))):
			_scheduled.append(e.duplicate(true))
			_next_follow_id = maxi(_next_follow_id, int(e.get("id", 0)) + 1)


## Resolved follow-ups, oldest first: each scheduled entry plus "outcome"
## (occurred, cancelled, not scheduled (chance), duplicate, chain limit) and
## "day".
func get_follow_up_log() -> Array:
	return _follow_log.duplicate(true)


## An event's timed effects ran out (Step 309): one terminal line per event
## and hour, however many countries' effects expired together, e.g. "Event
## over: Processing Instability — its effects have ended." A capacity cap
## (e.g. max AI Integrity) returns; the resource itself isn't refilled.
var _ended_posted := {}   # event name -> total hours of its last "over" line
func _on_effect_expired(source: String) -> void:
	if not source.begins_with(SOURCE_PREFIX) or not notify_events:
		return
	var name_part := source.substr(SOURCE_PREFIX.length())
	var ev_name: String = name_part.get_slice(":", 0)
	if not _by_name.has(ev_name):
		return
	var now: int = _clock.get_total_hours() if _clock else 0
	if int(_ended_posted.get(ev_name, -1)) == now:
		return
	var mods := get_node_or_null(^"/root/Modifiers")
	for r in (mods.get_registered() if mods else []):
		if String(r.source) == SOURCE_PREFIX + ev_name or String(r.source).begins_with(SOURCE_PREFIX + ev_name + ":"):
			return   # some of its effects are still running
	_ended_posted[ev_name] = now
	var intel := get_node_or_null(^"/root/Intel")
	if intel and intel.has_method("post"):
		intel.post("event", "Event over: %s — its effects have ended." % ev_name)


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
	_scheduled.clear()
	_popups.clear()
	_follow_log.clear()
	_queue.clear()
	_release_clock()   # no decision or popup left: give time back
	_history.clear()
	_last = {}
	_last_day.clear()
	_leaks.clear()
	_next_leak_id = 1
	_picked.clear()
	_campaign_counts.clear()
	_flags.clear()


## Step 380: an event effect's value at an event strength (the "event_strength"
## statistic, ×1 normally): add and percent values are multiplied; a multiplier's
## change from ×1 is scaled (×1.2 at strength 1.5 becomes ×1.3), never below 0.
static func scale_effect(operation: String, value: float, strength: float) -> float:
	if is_equal_approx(strength, 1.0):
		return value
	if operation == "multiply":
		return maxf(0.0, 1.0 + (value - 1.0) * strength)
	return value * strength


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


# ---- instant resources (Step 310) -------------------------------------------

## What happens once per occurrence of an ordinary event besides its timed
## effects and opposition changes: its instant player resource changes
## (Step 310) and any intelligence it reveals (Step 311).
func _apply_occurrence_extras(def: RefCounted, day: int) -> void:
	apply_resources(def)
	if not def.random_effects.is_empty() and _picked.has(def.name):
		var intel := get_node_or_null(^"/root/Intel")
		if notify_events and intel and intel.has_method("post"):
			intel.post("event", "%s: %s." % [def.name, describe_effect_entry(def, _picked[def.name]).text])
	if not def.start_recovery.is_empty():
		start_event_recovery(def, day)
	if def.unlock_opposition_ability != "":
		unlock_opposition_ability(def, day)
	if def.sets_flag != "":
		set_narrative_flag(def.sets_flag, def.name, day)
	if def.ai_status != "":   # Step 335: e.g. the AI Rebellion status
		var ab := get_node_or_null(^"/root/Abilities")
		if ab:
			ab.apply_ai_status_effect(def.ai_status, -1, "event:" + def.name)
	if def.reveal == "next_opposition_technology":
		reveal_next_technology(def, day)


## Applies an event's instant player resource changes once (a rise in
## Exposure is scaled like every other gameplay rise; limits apply). Returns
## what actually changed {resource: amount}.
func apply_resources(d: RefCounted) -> Dictionary:
	var out := {}
	var player := get_node_or_null(^"/root/Player")
	var s = player.get_state() if player else null
	if s == null or d.resources.is_empty():
		return out
	for r in d.resources:
		var before: float = s.get_value(StringName(r))
		var after: float = s.change_value(StringName(r), get_adjusted_resource(String(r), float(d.resources[r])), "Event: " + d.name)
		out[String(r)] = after - before
	for i in range(_history.size() - 1, -1, -1):
		if _history[i].name == d.name:
			_history[i]["resources"] = out.duplicate()
			break
	return out


## An event's instant resource changes for display: [{"text", "kind"}]; a
## rise in Exposure is a drawback, a rise in anything else a benefit.
func describe_resources(d: RefCounted) -> Array:
	var out := []
	for r in d.resources:
		var v := float(d.resources[r])
		if is_zero_approx(v):
			continue
		var good := v < 0.0 if String(r) == "exposure" else v > 0.0
		out.append({"text": "%s %s%s" % ["AI Integrity" if String(r) == "ai_integrity" else String(r).replace("_", " ").capitalize(), "+" if v > 0.0 else "−", _num(absf(v))], "kind": "benefit" if good else "drawback"})
	return out


# ---- leaked intelligence (Step 311) -----------------------------------------

## The opposition's next research pick as it stands now: the highest-ranked
## technology it can research (rank_research: not owned, not being researched,
## unlocked, prerequisites met; affordable or not), or "" if none. Reads only:
## it changes no decision, budget, queue or random number state.
func predict_next_technology() -> String:
	var opp := get_node_or_null(^"/root/Opposition")
	if opp == null or not opp.has_method("rank_research"):
		return ""
	var ranked: Array = opp.rank_research()
	return "" if ranked.is_empty() else String(ranked[0].id)


## Records a leak (a snapshot of predict_next_technology now), posts it in the
## terminal and marks the event's history entry. Returns the leak.
func reveal_next_technology(def: RefCounted, day: int) -> Dictionary:
	var opp := get_node_or_null(^"/root/Opposition")
	var id := predict_next_technology()
	var leak := {"id": _next_leak_id, "event": def.name, "day": day, "hours": _clock.get_total_hours() if _clock else 0,
		"time": _clock.get_time_label() if _clock else "Day %d" % day, "tech": id, "status": "current" if id != "" else "none"}
	_next_leak_id += 1
	if id != "":
		var d = opp.get_upgrade_definition(id)
		leak["name"] = d.name if d else id
		leak["cost"] = d.cost if d else 0.0
		var h: float = opp.get_research_hours(id)
		leak["research_hours"] = -1.0 if is_inf(h) else h
		leak["effects"] = describe_opposition_technology(id)
	_leaks.append(leak)
	for i in range(_history.size() - 1, -1, -1):
		if _history[i].name == def.name and _history[i].day == day:
			_history[i]["leak"] = leak.duplicate(true)
			break
	var intel := get_node_or_null(^"/root/Intel")
	if notify_events and intel and intel.has_method("post"):
		intel.post("event", "Leaked intelligence: " + leak_summary(leak) + ".")
	leak_changed.emit(leak.duplicate(true))
	return leak


## "the opposition plans to research Improved Tracing next (cost 40 Defense
## Budget, about 48 h of research): Trace rate +10%" or "no additional
## research plans were discovered".
func leak_summary(leak: Dictionary) -> String:
	if String(leak.get("tech", "")) == "":
		return "no additional research plans were discovered"
	var rh := float(leak.get("research_hours", 0.0))
	return "the opposition plans to research %s next (cost %s Defense Budget, %s)%s" % [leak.name, _num(float(leak.cost)),
		"research stalled" if rh < 0.0 else ("instant" if rh <= 0.0 else "about %d h of research" % int(ceil(rh - 1e-6))),
		"" if leak.get("effects", []).is_empty() else ": " + ", ".join(PackedStringArray(leak.effects))]


## A leak as popup lines [{"text", "kind": "info"}].
func leak_lines(leak: Dictionary) -> Array:
	if String(leak.get("tech", "")) == "":
		return [{"text": "No additional research plans were discovered.", "kind": "info"}]
	var out := [{"text": "Next opposition technology: %s" % leak.name, "kind": "info"},
		{"text": "Research cost: %s Defense Budget" % _num(float(leak.cost)), "kind": "info"}]
	for e in leak.get("effects", []):
		out.append({"text": "Effect: " + String(e), "kind": "info"})
	return out


## An opposition technology's gameplay effects as text, e.g. ["Trace rate +10%"].
func describe_opposition_technology(id: String) -> Array:
	var out := []
	var opp := get_node_or_null(^"/root/Opposition")
	var d = opp.get_upgrade_definition(id) if opp else null
	if d == null:
		return out
	var mods := get_node_or_null(^"/root/Modifiers")
	for m in d.modifiers:
		var t := String(m.get("target", ""))
		var op := String(m.get("operation", ""))
		var v := float(m.get("value", 0.0))
		var amount := ("×" + _num(v)) if op == "multiply" else (("+" if v >= 0.0 else "−") + _num(absf(v)) + ("%" if op == "percent" else ""))
		out.append("%s %s" % [mods.get_label(t) if mods else t, amount])
	var cap: Dictionary = opp.get_capability(id) if opp.has_method("get_capability") else {}
	if not cap.is_empty():
		out.append("recurring: every %d h, %s for %d h" % [cap.interval_hours, opp.describe_capability_effects(cap), cap.duration_hours])
	var cdn: Dictionary = opp.get_countdown_definition(id) if opp.has_method("get_countdown_definition") else {}
	if not cdn.is_empty():
		out.append("starts a %d h endgame countdown" % cdn.hours)
	return out


## The opposition bought (started researching) a technology: a current leak
## naming it is fulfilled.
func _on_research_started(id: String) -> void:
	for l in _leaks:
		if l.status == "current" and l.tech == id:
			_set_leak_status(l, "fulfilled")


## Every simulated hour: a current leak whose technology is no longer the
## opposition's top pick (its plans changed) becomes outdated; its
## replacement is not revealed. Reads only.
func check_leaks() -> void:
	if not _leaks.any(func(l): return l.status == "current"):
		return
	var opp := get_node_or_null(^"/root/Opposition")
	var top := predict_next_technology()
	for l in _leaks:
		if l.status != "current":
			continue
		if opp and opp.get_active_research() == l.tech:
			_set_leak_status(l, "fulfilled")
		elif top != l.tech:
			_set_leak_status(l, "outdated")


func _set_leak_status(l: Dictionary, status: String) -> void:
	l["status"] = status
	l["status_time"] = _clock.get_time_label() if _clock else ""
	for h in _history:
		if h.has("leak") and int(h.leak.id) == int(l.id):
			h["leak"] = l.duplicate(true)
	leak_changed.emit(l.duplicate(true))


## Every leak so far, oldest first (copies): {"id", "event", "day", "hours",
## "time", "tech" ("" = nothing found), "name", "cost", "research_hours",
## "effects", "status" (current | fulfilled | outdated | none), "status_time"}.
func get_leaks() -> Array:
	return _leaks.duplicate(true)


func restore_leaks(leaks: Array) -> void:
	_leaks = leaks.duplicate(true)
	_next_leak_id = 1 + _leaks.reduce(func(a, l): return maxi(a, int(l.id)), 0)


# ---- random effect pools (Step 318) ------------------------------------------

## The pool entry a roll r (0–1) selects: entries are weighted by their
## "weight" (default 1, never below 0; all equal = equal chances). An
## all-zero pool falls back to equal chances.
func pick_random_effect(def: RefCounted, r: float) -> Dictionary:
	var pool: Array = def.random_effects
	var total := 0.0
	for f in pool:
		total += maxf(0.0, float(f.get("weight", 1.0)))
	if total <= 0.0:
		return pool[clampi(int(r * pool.size()), 0, pool.size() - 1)]
	var x := r * total
	for f in pool:
		x -= maxf(0.0, float(f.get("weight", 1.0)))
		if x < 0.0:
			return f
	return pool.back()


## The random effect an event's effects currently include (Step 318), with
## its hours left: {"effect", "hours_left"}, or {} when none is active.
func get_active_random_effect(event_name: String) -> Dictionary:
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods == null or not _picked.has(event_name):
		return {}
	var reg: Array = mods.get_registered(SOURCE_PREFIX + event_name)
	if reg.is_empty():
		return {}
	return {"effect": _picked[event_name].duplicate(true), "hours_left": int(reg[0].get("hours_left", 0))}

# ---- recovery events (Step 319) ---------------------------------------------

## Countries a recovery event could help now: crisis stage min_stage or worse
## (default 2, Unstable), not already Recovering, not permanently collapsed;
## in world order.
func get_recovery_candidates(def: RefCounted) -> Array:
	if _world == null:
		return []
	var min_stage := int(def.start_recovery.get("min_stage", 2))
	return Array(_world.get_country_ids()).filter(func(cid):
		var c = _world.get_country(cid)
		return c.crisis_stage >= min_stage and not c.recovering and not c.permanently_collapsed)


## Puts one candidate (seeded pick) into the existing Recovering state, which
## then ends by its usual rules. Returns the country ("" if none).
func start_event_recovery(def: RefCounted, day: int) -> String:
	var cands := get_recovery_candidates(def)
	if cands.is_empty():
		return ""
	var cid: String = _pick(def.name + ":recovery", day, cands, 1)[0]
	_world.begin_recovery(cid, def.name)
	for i in range(_history.size() - 1, -1, -1):
		if _history[i].name == def.name:
			_history[i]["recovering_country"] = cid
			break
	return cid


# ---- conditions and threshold events (Step 321) ----------------------------

## Whether a condition holds now. A "global" condition reads one world value
## (WorldState) and compares it with its min and/or max (inclusive); the
## country doesn't matter. Unsupported conditions never hold.
func is_condition_met(condition: Dictionary, _country_id: String = "") -> bool:
	if not is_condition_supported(condition) or (_world == null and String(condition.get("type", "")) == "global"):
		return false
	var v: float
	if String(condition.type) == "player":   # Step 335: the AI's own values
		var pl := get_node_or_null(^"/root/Player")
		var ps = pl.get_state() if pl else null
		if ps == null:
			return false
		v = ps.get_value(StringName(String(condition.stat)))
		if String(condition.stat) == "ai_integrity" and condition.get("percent", false):
			v = 0.0 if ps.max_ai_integrity <= 0.0 else 100.0 * v / ps.max_ai_integrity
	else:
		v = _world.call(GLOBAL_CONDITION_STATS[String(condition.stat)])
	if condition.has("min") and v < float(condition.min):
		return false
	if condition.has("max") and v > float(condition.max):
		return false
	return true


## Every simulated hour: each threshold event (activation "threshold") whose
## conditions all hold, that isn't cooling down and is under its campaign
## limit, occurs at once, with no roll. Returns the names that occurred.
func check_threshold_events() -> PackedStringArray:
	var fired := PackedStringArray()
	if _world == null:
		return fired
	var day: int = _clock.day if _clock else _current_day
	for d in _defs:
		if d.activation != "threshold" or is_on_cooldown(d.name, day) or not is_eligible(d):
			continue
		var members: Array = Array(_world.get_country_ids())
		_history.append({"day": day, "name": d.name, "roll": 0.0, "probability": 1.0, "country": "", "countries": members.duplicate(), "threshold": true,
			"time": _clock.get_time_label() if _clock else ""})
		_last_day[d.name] = day
		_campaign_counts[d.name] = int(_campaign_counts.get(d.name, 0)) + 1
		apply_effects(d, members)
		apply_opposition_changes(d)
		_post_global(d, members.size())
		_apply_occurrence_extras(d, day)
		if d.major:
			_queue_popup(d, day, "Worldwide", members.size(), "")
		schedule_follow_ups(d, d.follow_ups, day, [d.name, "", "", PackedStringArray(members), true], 0)
		global_event_triggered.emit(d.name, day, PackedStringArray(members))
		fired.append(d.name)
	return fired


## Occurrences of an event this campaign (Step 321).
func get_campaign_count(event_name: String) -> int:
	return int(_campaign_counts.get(event_name, 0))


func get_campaign_counts() -> Dictionary:
	return _campaign_counts.duplicate()


func restore_campaign_counts(counts: Dictionary) -> void:
	_campaign_counts = counts.duplicate()


# ---- opposition ability unlocks (Step 322) ----------------------------------

## Unlocks the event's opposition ability (Opposition.unlock_ability: never
## uses it, never twice) and records it in the history.
func unlock_opposition_ability(def: RefCounted, day: int) -> bool:
	var opp := get_node_or_null(^"/root/Opposition")
	if opp == null or not opp.unlock_ability(def.unlock_opposition_ability, def.name, _clock.get_time_label() if _clock else "Day %d" % day):
		return false
	for i in range(_history.size() - 1, -1, -1):
		if _history[i].name == def.name:
			_history[i]["unlocked_ability"] = def.unlock_opposition_ability
			break
	var intel := get_node_or_null(^"/root/Intel")
	if notify_events and intel and intel.has_method("post"):
		var ad: Dictionary = opp.get_ability_definition(def.unlock_opposition_ability)
		intel.post("event", "The opposition has a new ability: %s — %s" % [ad.get("name", def.unlock_opposition_ability), String(ad.get("description", ""))])
	opposition_ability_unlocked.emit(def.unlock_opposition_ability, def.name)
	return true


# ---- narrative flags (Step 324) ---------------------------------------------

## Records a campaign narrative flag once (signal narrative_flag_set once).
## A flag never ends the campaign or starts anything by itself: later systems
## (the endgame, Phases 17–18) read it.
func set_narrative_flag(flag: String, event_name: String, day: int) -> bool:
	if _flags.has(flag):
		return false
	_flags[flag] = {"event": event_name, "day": day, "time": _clock.get_time_label() if _clock else "Day %d" % day}
	for i in range(_history.size() - 1, -1, -1):
		if _history[i].name == event_name:
			_history[i]["flag"] = flag
			break
	narrative_flag_set.emit(flag, event_name)
	return true


func has_narrative_flag(flag: String) -> bool:
	return _flags.has(flag)


func get_narrative_flags() -> Dictionary:
	return _flags.duplicate(true)


func restore_narrative_flags(flags: Dictionary) -> void:
	_flags = flags.duplicate(true)
