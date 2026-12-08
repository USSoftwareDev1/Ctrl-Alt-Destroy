extends SceneTree
## Permanent check: no player resource (Data, Compute, Energy, AI Integrity,
## Exposure) can ever become negative.
##
## Run from the project folder (exit code 0 = pass, 1 = fail):
##   Godot_v4.7.2-stable_win64_console.exe --path . --quit-after 20000 --script res://tests/player_resources_test.gd
##
## Tries every way a resource can change today, with hostile values (large
## negatives, -0.0, NaN, -infinity): setting a property directly, set_value(),
## change_value(), try_spend_data(), try_consume_/restore_compute and _energy,
## from_dict(), starting values from a config, and the Player global's hourly
## income (including a negative rate). Then runs 20,000 seeded random
## operations and checks every resource after each one.
## Not part of the game: the tests/ folder is excluded from exports.

const PS := preload("res://scripts/simulation/player_state.gd")
const HOSTILE := [-1.0, -0.0001, -0.0, -100.0, -1.0e12, NAN, -INF]

var _fails := 0
var _checks := 0


func _check(label: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
		print("FAIL ", label, ("  " + detail) if detail != "" else "")
	else:
		print("PASS ", label)


# Resources that are below zero, NaN, or would be shown or saved with a minus
# sign. (Godot treats -0.0 as equal to 0 and prints and saves it as 0.0, so a
# zero is fine either way.)
func _bad(s) -> Array:
	var out := []
	for r in PS.RESOURCES:
		var v: float = s.get(r)
		if is_nan(v) or v < 0.0 or str(v).begins_with("-") or JSON.stringify(v).begins_with("-") or str(floori(v)).begins_with("-"):
			out.append("%s=%s" % [r, str(v)])
	return out


func _init() -> void:
	await process_frame
	var clock: Node = root.get_node("SimClock")
	clock.print_each_hour = false
	clock.set_paused(true)

	# 1. Every direct way of writing a value, with every hostile value.
	var bad := []
	for r in PS.RESOURCES:
		for v in HOSTILE:
			var a = PS.new(); a.set(r, v)
			var b = PS.new(); b.set_value(r, v)
			var c = PS.new(); c.change_value(r, v)
			var d = PS.new(); d.change_value(r, -1.0e15)
			var e = PS.from_dict({String(r): v})
			for s in [a, b, c, d, e]:
				if not _bad(s).is_empty(): bad.append("%s %s: %s" % [r, str(v), _bad(s)])
	_check("setting, set_value, change_value and from_dict with negatives, -0, NaN and -inf never leave a negative", bad.is_empty(), str(bad.slice(0, 5)))

	# 2. Spending, consuming and restoring.
	var s = PS.new()
	var refused := []
	for amt in [150.0, 100.0001, -5.0, NAN, INF, -INF]:
		for f in ["try_spend_data", "try_consume_compute", "try_consume_energy"]:
			if s.call(f, amt): refused.append("%s(%s) succeeded" % [f, amt])
	for amt in [-5.0, NAN, INF, -INF]:
		for f in ["restore_compute", "restore_energy"]:
			if s.call(f, amt): refused.append("%s(%s) succeeded" % [f, amt])
	_check("overspending and invalid amounts are refused by every spend/consume/restore function", refused.is_empty() and _bad(s).is_empty(), str(refused))
	s.try_spend_data(100.0); s.try_consume_compute(100.0); s.try_consume_energy(100.0)
	_check("spending exactly everything leaves 0",[s.data, s.compute, s.energy] == [0.0, 0.0, 0.0] and _bad(s).is_empty(), str(_bad(s)))

	# 3. Starting values from a config with negative numbers.
	var cfg: Resource = load("res://scripts/simulation/player_config.gd").new()
	cfg.start_data = -50.0; cfg.start_compute = -0.0; cfg.start_energy = NAN; cfg.start_ai_integrity = -10.0; cfg.start_exposure = -1.0
	_check("a config with negative starting values still gives no negative resource", _bad(PS.from_config(cfg)).is_empty(), str(_bad(PS.from_config(cfg))))

	# 4. Player's hourly income with a negative rate drains Data to 0, never below.
	var player: Node = root.get_node("Player")
	var live: Resource = load("res://config/player_config.tres")
	var rate: float = live.data_per_hour
	live.data_per_hour = -7.0
	clock.reset(); player.reset()
	clock.set_paused(false); clock.advance_hours(100); clock.set_paused(true)
	_check("hourly income at −7 Data per hour for 100 hours stops at 0", player.get_state().data == 0.0 and _bad(player.get_state()).is_empty(), str(player.get_state().to_dict()))
	live.data_per_hour = rate
	clock.reset(); player.reset()

	# 5. 20,000 seeded random operations, checking after each one.
	var rng := RandomNumberGenerator.new()
	rng.seed = 48
	var r = PS.new()
	var first_bad := ""
	var ops := ["set", "set_value", "change_value", "spend", "consume_c", "consume_e", "restore_c", "restore_e", "dict"]
	for i in 20000:
		var res: StringName = PS.RESOURCES[rng.randi() % PS.RESOURCES.size()]
		var amt: float = rng.randf_range(-500.0, 500.0)
		if rng.randf() < 0.05: amt = HOSTILE[rng.randi() % HOSTILE.size()]
		match ops[rng.randi() % ops.size()]:
			"set": r.set(res, amt)
			"set_value": r.set_value(res, amt)
			"change_value": r.change_value(res, amt)
			"spend": r.try_spend_data(amt)
			"consume_c": r.try_consume_compute(amt)
			"consume_e": r.try_consume_energy(amt)
			"restore_c": r.restore_compute(amt)
			"restore_e": r.restore_energy(amt)
			"dict": r = PS.from_dict(r.to_dict())
		if not _bad(r).is_empty():
			first_bad = "operation %d: %s" % [i, _bad(r)]
			break
	_check("20,000 random operations (seed 48): no resource is ever negative", first_bad == "", first_bad)

	print("RESULT: %s (%d checks)" % ["all passed" if _fails == 0 else "%d failed" % _fails, _checks])
	quit(0 if _fails == 0 else 1)
