extends SceneTree
## Permanent check: modifiers stack and expire correctly (Phase 11).
##
## Run from the project folder (exit code 0 = pass, 1 = fail):
##   Godot_v4.7.2-stable_win64_console.exe --path . --quit-after 20000 --script res://tests/modifier_stacking_test.gd
##
## Stacking follows V = clamp((B + A)(1 + M)Q, L, U): flat modifiers add (A),
## percentages add together (M, never below −100%), multipliers multiply each
## other (Q), a count (e.g. an upgrade's level) repeats a modifier, the order
## never matters, the stat's limits apply last, and conditional and
## per-country modifiers only count where they apply. Expiry: a temporary
## modifier counts for exactly its duration in simulated hours, one hour per
## sim tick, whatever the speed, never while paused; restarting it restarts
## its duration; removing its source removes it at once; timed abilities,
## devolved or disabled upgrades and a new game leave nothing behind.
## Finally 3,000 seeded random operations are compared against an independent
## model of the formula.
##
## Uses its own fixture modifiers, upgrades and abilities (not the game's
## data), so balancing changes don't affect it.
## Not part of the game: the tests/ folder is excluded from exports.

var _fails := 0
var _checks := 0
var mods: Node
var clock: Node


func _check(label: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
		print("FAIL ", label, ("  " + detail) if detail != "" else "")
	else:
		print("PASS ", label)


func _near(a: float, b: float) -> bool:
	return absf(a - b) <= 0.000001 * maxf(1.0, absf(b))


func _ticks(n: int) -> void:
	clock.set_paused(false)
	clock.advance_hours(n)
	clock.set_paused(true)


func _clear(sources: Array) -> void:
	for s in sources:
		mods.unregister_source(s)
	mods.refresh("Test")


func _init() -> void:
	await process_frame
	root.get_node("Synergies").load_entries([])   # fixtures only: the game's synergies and conflicts are switched off
	root.get_node("AntiSynergies").load_entries([])
	root.get_node("EventManager").load_entries([])   # random events (Phase 15) too: they register their own modifiers
	await process_frame
	clock = root.get_node("SimClock")
	clock.print_each_hour = false
	clock.set_paused(true)
	mods = root.get_node("Modifiers")
	var up: Node = root.get_node("Upgrades")
	var ab: Node = root.get_node("Abilities")
	var player: Node = root.get_node("Player")
	var reg = mods.registry
	# A stat with no other modifiers and wide limits for the stacking checks.
	var S := "research_efficiency"   # limits 0.1–10 in the registry
	_check("start: nothing registered", mods.get_registered().is_empty(), str(mods.get_registered()))

	# --- Stacking ----------------------------------------------------------------
	mods.register_flat("a", S, 1.0); mods.register_flat("b", S, 0.5); mods.register_flat("c", S, -0.25)
	mods.refresh("Test")
	_check("flat modifiers add: 1 + 1 + 0.5 − 0.25 = 2.25", _near(mods.get_value(S, 1.0), 2.25))
	_clear(["a", "b", "c"])
	mods.register_percent("a", S, 10.0); mods.register_percent("b", S, 15.0)
	mods.refresh("Test")
	_check("percentages add, they don't compound: +10% +15% = ×1.25 (not ×1.265)", _near(mods.get_value(S, 1.0), 1.25))
	_clear(["a", "b"])
	mods.register_multiplier("a", S, 1.5); mods.register_multiplier("b", S, 2.0)
	mods.refresh("Test")
	_check("multipliers compound: ×1.5 × ×2 = ×3", _near(mods.get_value(S, 1.0), 3.0))
	_clear(["a", "b"])
	mods.register_flat("a", S, 0.5); mods.register_percent("b", S, 20.0); mods.register_multiplier("c", S, 1.5); mods.register_percent("d", S, -10.0)
	mods.refresh("Test")
	_check("all three together: (1 + 0.5) × (1 + 20% − 10%) × 1.5 = 2.475", _near(mods.get_value(S, 1.0), 2.475))
	var order_a: float = mods.get_value(S, 1.0)
	_clear(["a", "b", "c", "d"])
	mods.register_percent("d", S, -10.0); mods.register_multiplier("c", S, 1.5); mods.register_percent("b", S, 20.0); mods.register_flat("a", S, 0.5)
	mods.refresh("Test")
	_check("the order of registration never matters", _near(mods.get_value(S, 1.0), order_a))
	_clear(["a", "b", "c", "d"])
	mods.register_flat("a", S, 0.25, 3); mods.register_percent("b", S, 10.0, 3); mods.register_multiplier("c", S, 1.1, 3)
	mods.refresh("Test")
	_check("counts repeat a modifier: (1 + 0.75) × 1.3 × 1.1³ = 3.028", _near(mods.get_value(S, 1.0), 1.75 * 1.3 * pow(1.1, 3)))
	_clear(["a", "b", "c"])
	mods.register_flat("a", S, 2.0); mods.register_percent("b", S, -150.0)
	mods.refresh("Test")
	_check("percentages stop at −100%, and then the minimum applies: 0 → 0.1", _near(mods.get_value(S, 1.0), 0.1))
	_clear(["a", "b"])
	mods.register_multiplier("a", S, 50.0)
	mods.refresh("Test")
	_check("the maximum applies after combining: ×50 → 10", _near(mods.get_value(S, 1.0), 10.0))
	_clear(["a"])
	mods.register_percent("a", S, 30.0); mods.register_percent("b", S, 20.0); mods.register_flat("b", S, 1.0)
	mods.refresh("Test")
	mods.unregister_source("b"); mods.refresh("Test")
	_check("removing one source removes only its part: back to ×1.3", _near(mods.get_value(S, 1.0), 1.3))
	_clear(["a"])
	mods.register_percent("boost", "positive_effects", 50.0)
	mods.register_percent("perm", S, 20.0)
	mods.register_temporary("temp", "propagation", "percent", 20.0, "", 5)
	mods.refresh("Test")
	_check("the upgrade boost strengthens permanent modifiers (+20% → +30%) but not temporary ones", _near(mods.get_value(S, 1.0), 1.3) and _near(mods.get_value("propagation", 1.0), 1.2))
	_clear(["boost", "perm", "temp"])
	mods.register_temporary("cty", "spread_threshold", "multiply", 0.5, "SOUTHASIA", 0)
	mods.register_flat("glob", "spread_threshold", 10.0)
	mods.refresh("Test")
	_check("per-country modifiers count only for their country; global ones everywhere", _near(mods.get_value_for("spread_threshold", "SOUTHASIA", 20.0), 15.0) and _near(mods.get_value_for("spread_threshold", "NORTHAMERICA", 20.0), 30.0) and _near(mods.get_value("spread_threshold", 20.0), 30.0))
	_clear(["cty", "glob"])
	var st = player.get_state()
	st.set_value(&"exposure", 10.0)
	mods.register_percent("cond", S, 50.0, 1, {"resource": "exposure", "at_least": 40})
	mods.refresh("Test")
	var off: float = mods.get_value(S, 1.0)
	st.set_value(&"exposure", 40.0, "Test")
	var on: float = mods.get_value(S, 1.0)
	st.set_value(&"exposure", 39.0, "Test")
	_check("conditional modifiers stack only while their condition holds (×1 → ×1.5 → ×1)", _near(off, 1.0) and _near(on, 1.5) and _near(mods.get_value(S, 1.0), 1.0))
	_clear(["cond"])
	st.set_value(&"exposure", 0.0)

	# --- Expiry ------------------------------------------------------------------
	mods.register_temporary("t2", S, "add", 1.0, "", 2)
	mods.register_temporary("t4", S, "add", 2.0, "", 4)
	mods.register_temporary("t0", S, "add", 4.0, "", 0)
	mods.refresh("Test")
	var seen := []
	for h in 6:
		seen.append(mods.get_value(S, 1.0))
		_ticks(1)
	seen.append(mods.get_value(S, 1.0))
	_check("each temporary modifier counts for exactly its duration (2 h, 4 h), one without a duration stays: 8 8 7 7 5 5 5", seen.map(func(v): return snappedf(v, 0.001)) == [8.0, 8.0, 7.0, 7.0, 5.0, 5.0, 5.0], str(seen))
	_clear(["t0"])
	mods.register_temporary("p", S, "add", 1.0, "", 3)
	mods.refresh("Test")
	clock.advance_hours(10)   # paused: no ticks
	_check("paused: no time passes, nothing expires", mods.get_registered("p")[0].hours_left == 3)
	clock.set_paused(false)
	clock.set_speed(4.0)
	clock.tick(clock.real_seconds_per_hour * 2.0 / 4.0)   # 2 simulated hours at 4×
	clock.set_speed(1.0)
	clock.set_paused(true)
	_check("speed doesn't matter: 2 simulated hours at 4× leave 1 h", mods.get_registered("p")[0].hours_left == 1)
	mods.unregister_source("p")
	mods.register_temporary("p", S, "add", 1.0, "", 3)
	_check("registering the source again restarts its duration (3 h)", mods.get_registered("p")[0].hours_left == 3)
	mods.unregister_source("p"); mods.refresh("Test")
	_check("removing a source removes it at once", mods.get_registered("p").is_empty() and _near(mods.get_value(S, 1.0), 1.0))
	# A timed ability (fixture): its effect and its modifiers end together.
	ab.load_entries([{"id": "fx_timed", "name": "Fixture Timed", "duration": 3, "cooldown": 1, "target_type": "global",
		"modifiers": [{"target": S, "operation": "multiply", "value": 2}]}])
	ab.use("fx_timed", "", &"", true)
	var by_hour := []
	for h in 4:
		by_hour.append([snappedf(mods.get_value(S, 1.0), 0.001), ab.get_effect_remaining("fx_timed")])
		_ticks(1)
	_check("a timed ability's modifiers expire in the same tick as its effect (×2 for 3 h)", by_hour == [[2.0, 3], [2.0, 2], [2.0, 1], [1.0, 0]], str(by_hour))
	ab.use("fx_timed", "", &"", true)
	_ticks(2)
	ab.use("fx_timed", "", &"", true)
	_check("using it again restarts both durations (3 h)", ab.get_effect_remaining("fx_timed") == 3 and mods.get_registered("ability:fx_timed")[0].hours_left == 3)
	_ticks(3)
	_check("…then both end together", ab.get_effect_remaining("fx_timed") == 0 and mods.get_registered("ability:fx_timed").is_empty())
	ab.load_file("res://data/abilities/abilities.json")
	# Upgrades (fixture): devolve and disable remove their modifiers.
	up.load_entries([{"id": "fx_up", "name": "Fixture Upgrade", "cost": 1, "max_level": 2, "modifiers": [{"target": S, "operation": "percent", "value": 25}]}])
	st.set_value(&"data", 10.0)
	up.purchase("fx_up"); up.purchase("fx_up")
	var two: float = mods.get_value(S, 1.0)
	up.devolve("fx_up")
	var one: float = mods.get_value(S, 1.0)
	up.set_disabled("fx_up", true)
	var disabled: float = mods.get_value(S, 1.0)
	up.set_disabled("fx_up", false)
	_check("upgrade levels stack (×1.5) and come off when devolved (×1.25), disabled (×1) and enabled (×1.25)", _near(two, 1.5) and _near(one, 1.25) and _near(disabled, 1.0) and _near(mods.get_value(S, 1.0), 1.25))
	# A new game leaves nothing behind.
	ab.use("resonance_burst", "", &"", true)
	mods.register_temporary("stray", S, "add", 1.0, "", 5)
	up.load_file("res://data/upgrades/upgrades.json")
	player.reset()
	mods.unregister_source("stray")   # a registration outside any system: its owner removes it
	mods.refresh("Test")
	_check("a new game removes every upgrade and timed-effect modifier", mods.get_registered().is_empty(), str(mods.get_registered()))

	# --- 3,000 seeded random operations against an independent model --------------
	var stats := ["research_efficiency", "upkeep_data", "propagation", "influence_received"]
	var bases := {"research_efficiency": 1.0, "upkeep_data": 1.0, "propagation": 1.0, "influence_received": 1.0}
	var model := {}   # source -> [{stat, op, value, count, hours}]
	var rng := RandomNumberGenerator.new()
	rng.seed = 200
	var first_bad := ""
	for i in 3000:
		var roll := rng.randi() % 10
		var source := "r%d" % (rng.randi() % 12)
		if roll < 5:
			var stat: String = stats[rng.randi() % stats.size()]
			var op: String = ["add", "percent", "multiply"][rng.randi() % 3]
			var value: float = [rng.randf_range(-0.5, 0.5), rng.randf_range(-40.0, 40.0), rng.randf_range(0.5, 1.6)][["add", "percent", "multiply"].find(op)]
			var temp := rng.randf() < 0.5
			var hours := rng.randi_range(1, 6) if temp else 0
			var count := 1 if temp else rng.randi_range(1, 3)
			var ok: bool
			if temp:
				ok = mods.register_temporary(source, stat, op, value, "", hours)
			else:
				match op:
					"add": ok = mods.register_flat(source, stat, value, count)
					"percent": ok = mods.register_percent(source, stat, value, count)
					_: ok = mods.register_multiplier(source, stat, value, count)
			if ok:
				model.get_or_add(source, []).append({"stat": stat, "op": op, "value": value, "count": count, "hours": hours})
			mods.refresh("Test")
		elif roll < 7:
			mods.unregister_source(source)
			model.erase(source)
			mods.refresh("Test")
		else:
			var n := rng.randi_range(1, 3)
			for h in n:
				_ticks(1)
				for s in model.keys():
					var keep := []
					for m in model[s]:
						if m.hours > 0:
							m.hours -= 1
							if m.hours <= 0:
								continue
						keep.append(m)
					if keep.is_empty():
						model.erase(s)
					else:
						model[s] = keep
		for stat in stats:
			var a := 0.0
			var pct := 0.0
			var q := 1.0
			for s in model:
				for m in model[s]:
					if m.stat != stat:
						continue
					match m.op:
						"add": a += m.value * m.count
						"percent": pct += m.value * m.count
						_: q *= pow(m.value, m.count)
			var raw: float = (bases[stat] + a) * maxf(0.0, 1.0 + pct / 100.0) * q
			var want: float = reg.clamp_value(stat, raw)
			var got: float = mods.get_value(stat, bases[stat])
			if not _near(got, want):
				first_bad = "operation %d, %s: engine %s, model %s" % [i, stat, got, want]
				break
		if first_bad != "":
			break
	_check("3,000 random registrations, removals and ticks (seed 200): the engine always matches the model", first_bad == "", first_bad)
	for s in model.keys():
		mods.unregister_source(s)
	mods.refresh("Test")

	print("RESULT: %s (%d checks)" % ["all passed" if _fails == 0 else "%d failed" % _fails, _checks])
	quit(0 if _fails == 0 else 1)
