extends SceneTree
## Permanent check: no country's AI influence can ever exceed 100 (or drop
## below 0).
##
## Run from the project folder (exit code 0 = pass, 1 = fail):
##   Godot_v4.7.2-stable_win64_console.exe --path . --quit-after 20000 --script res://tests/ai_influence_limit_test.gd
##
## Tries every way influence can change today, for every map country:
## WorldState.change_attribute() with huge amounts, setting the property
## directly, CountryState.set_value()/change_value(), loading from a
## dictionary, choosing a starting country with an oversized starting amount,
## and hourly growth with an extreme rate for thousands of hours. Also checks
## that growth stops announcing changes once a country is at 100.
## Not part of the game: the tests/ folder is excluded from exports.

const CS := preload("res://scripts/simulation/country_state.gd")
const HOSTILE := [100.0001, 150.0, 1.0e12, INF, NAN, -1.0, -INF]

var _fails := 0
var _checks := 0


func _check(label: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
		print("FAIL ", label, ("  " + detail) if detail != "" else "")
	else:
		print("PASS ", label)


func _ok(v: float) -> bool:
	return not is_nan(v) and v >= 0.0 and v <= 100.0


func _init() -> void:
	await process_frame
	root.get_node("EventManager").load_entries([])   # random events off (Phase 16 AI requests pause the clock until answered)
	var clock: Node = root.get_node("SimClock")
	clock.print_each_hour = false
	var ws: Node = root.get_node("WorldState")
	var player: Node = root.get_node("Player")
	var cfg: Resource = load("res://config/player_config.tres")
	cfg.print_history = false
	var saved := [cfg.starting_influence, cfg.starting_influence_per_hour, cfg.influence_growth_modifier, cfg.security_resistance]
	clock.reset(); ws.reset(); player.reset()

	# 1. Every direct way of writing a value, with hostile values.
	var bad := []
	for v in HOSTILE:
		var a = CS.new("T"); a.ai_influence = v
		var b = CS.new("T"); b.set_value(&"ai_influence", v)
		var c = CS.new("T"); c.change_value(&"ai_influence", v)
		var d = CS.from_dict({"country_id": "T", "ai_influence": v})
		for s in [a, b, c, d]:
			if not _ok(s.ai_influence): bad.append("%s → %s" % [str(v), str(s.ai_influence)])
	_check("setting, set_value, change_value and from_dict with 100.0001, 150, 10¹², ∞, NaN and negatives stay within 0–100", bad.is_empty(), str(bad.slice(0, 5)))

	# 2. WorldState.change_attribute on every country, pushed far past 100.
	bad.clear()
	for id in ws.get_country_ids():
		var r1: float = ws.change_attribute(id, &"ai_influence", 1.0e9)
		var r2: float = ws.change_attribute(id, &"ai_influence", 0.5)
		if r1 != 100.0 or r2 != 100.0 or ws.get_country(id).ai_influence != 100.0:
			bad.append("%s: %s, %s" % [id, r1, r2])
	_check("change_attribute(+10⁹) then +0.5 leaves all %d countries at exactly 100" % ws.get_country_count(), bad.is_empty(), str(bad.slice(0, 5)))
	ws.reset()

	# 3. Choosing a starting country with an oversized starting amount.
	cfg.starting_influence = 250.0
	player.reset()
	player.choose_starting_country("BRA")
	_check("starting influence of 250 still gives exactly 100", ws.get_country("BRA").ai_influence == 100.0, str(ws.get_country("BRA").ai_influence))
	cfg.starting_influence = saved[0]

	# 4. Hourly growth with an extreme rate, for thousands of hours, from every
	#    reachable value just under 100.
	cfg.starting_influence_per_hour = 100.0
	cfg.influence_growth_modifier = 10.0
	cfg.security_resistance = 0.0
	clock.reset(); ws.reset(); player.reset()
	player.choose_starting_country("JPN")
	var seen_over := []   # an array, because lambdas copy plain local variables
	var tick_check := func(_d, _h, _t):
		if ws.get_country("JPN").ai_influence > 100.0: seen_over.append(ws.get_country("JPN").ai_influence)
	clock.sim_tick.connect(tick_check)
	clock.advance_hours(3000)
	clock.sim_tick.disconnect(tick_check)
	clock.set_paused(true)
	_check("growth of 1,000 per hour for 3,000 hours: never above 100, ends at 100", seen_over.is_empty() and ws.get_country("JPN").ai_influence == 100.0, str(ws.get_country("JPN").ai_influence))
	cfg.starting_influence_per_hour = saved[1]
	cfg.influence_growth_modifier = saved[2]
	cfg.security_resistance = saved[3]
	bad.clear()
	# With diminishing returns (since the growth model) the last stretch is
	# slow, so run until 100 is reached (up to 5,000 hours), checking every hour.
	for start in [99.0, 99.9, 99.94, 99.999999]:
		clock.reset(); ws.reset(); player.reset()
		player.choose_starting_country("CHL")
		ws.get_country("CHL").ai_influence = start
		var hours := 0
		var over := false
		while ws.get_country("CHL").ai_influence < 100.0 and hours < 5000:
			clock.advance_hours(1); hours += 1
			if ws.get_country("CHL").ai_influence > 100.0: over = true
		clock.set_paused(true)
		if over or ws.get_country("CHL").ai_influence != 100.0: bad.append("%s → %s after %d h" % [start, ws.get_country("CHL").ai_influence, hours])
	_check("normal growth from 99, 99.9, 99.94 and 99.999999 never passes 100 and lands on exactly 100", bad.is_empty(), str(bad))

	# 5. A country already at 100 is never announced as changing again (its
	#    neighbours may still gain influence from it through spread).
	var at_limit := Array(ws.get_country_ids()).filter(func(id): return ws.get_country(id).ai_influence >= 100.0)
	var announced := []
	var on_change := func(id, a, _v):
		if a == &"ai_influence" and at_limit.has(id): announced.append(id)
	ws.country_changed.connect(on_change)
	clock.set_paused(false); clock.advance_hours(100); clock.set_paused(true)
	ws.country_changed.disconnect(on_change)
	_check("countries at 100 (%d of them) get no influence announcements over 100 more hours" % at_limit.size(), not at_limit.is_empty() and announced.is_empty(), str(announced.size()))

	# 6. Everyone everywhere is within range afterwards.
	_check("every country's influence is within 0–100", ws.get_all().all(func(c): return _ok(c.ai_influence)))

	clock.reset(); ws.reset(); player.reset()
	print("RESULT: %s (%d checks)" % ["all passed" if _fails == 0 else "%d failed" % _fails, _checks])
	quit(0 if _fails == 0 else 1)
