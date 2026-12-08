extends SceneTree
## Permanent check: changing one country's statistics never changes any other
## country's statistics (or that country's other attributes).
##
## Run from the project folder (exit code 0 = pass, 1 = fail):
##   Godot_v4.7.2-stable_win64_console.exe --path . --quit-after 20000 --script res://tests/country_isolation_test.gd
##
## Covers every map country and every attribute, through each way values can
## change today: WorldState.change_attribute(), setting a property directly,
## CountryState.set_value()/change_value(), and a debug button in the real
## interface. Derived attributes (infrastructure_health, which follows the
## country's sectors) can't be changed through change_attribute(); the test
## checks that they are refused, and that a sector change moves only that
## country's derived value. Also checks that lists handed out by WorldState are copies.
## Not part of the game: the tests/ folder is excluded from exports.

var _fails := 0
var _checks := 0


func _check(label: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
		print("FAIL ", label, ("  " + detail) if detail != "" else "")
	else:
		print("PASS ", label)


# Every value in the world, as one flat dictionary "ID.attribute" -> value.
func _snapshot(ws: Node, attrs: Array) -> Dictionary:
	var snap := {}
	for s in ws.get_all():
		for a in attrs:
			snap["%s.%s" % [s.country_id, a]] = s.get(a)
	return snap


# Keys whose values differ between two snapshots.
func _diff(a: Dictionary, b: Dictionary) -> Array:
	var out := []
	for k in a:
		if a[k] != b[k]:
			out.append(k)
	return out


func _init() -> void:
	await process_frame
	var ws: Node = root.get_node("WorldState")
	var clock: Node = root.get_node("SimClock")
	clock.print_each_hour = false
	clock.set_paused(true)
	var attrs: Array = load("res://scripts/simulation/country_state.gd").ATTRIBUTES
	var derived: Array = load("res://scripts/simulation/country_state.gd").DERIVED_ATTRIBUTES
	var ids: PackedStringArray = ws.get_country_ids()
	var start_checksum: int = ws.checksum()
	var base := _snapshot(ws, attrs)
	print("Isolation test: %d countries x %d attributes = %d values" % [ids.size(), attrs.size(), base.size()])

	# 1. Every country x every attribute, four ways of changing a value.
	var methods := ["change_attribute", "set property", "set_value", "change_value"]
	for m in methods:
		var leaks := []
		var missed := []
		for id in ids:
			var s = ws.get_country(id)
			for a in attrs:
				if m == "change_attribute" and derived.has(a):
					continue   # refused on purpose; checked below
				var key := "%s.%s" % [id, a]
				var old: float = s.get(a)
				var target: float = 37.0 if old != 37.0 else 63.0
				match m:
					"change_attribute": ws.change_attribute(id, a, target - old)
					"set property": s.set(a, target)
					"set_value": s.set_value(a, target)
					"change_value": s.change_value(a, target - old)
				var now := _snapshot(ws, attrs)
				var changed := _diff(base, now)
				if not is_equal_approx(s.get(a), target):
					missed.append(key)
				for k in changed:
					if k != key:
						leaks.append("%s changed %s" % [key, k])
				s.set(a, old)
		_check("%s: each of %d changes altered only its own value" % [m, ids.size() * attrs.size()], leaks.is_empty(), str(leaks.slice(0, 5)))
		_check("%s: every change took effect" % m, missed.is_empty(), str(missed.slice(0, 5)))
	_check("world restored exactly after all changes", ws.checksum() == start_checksum)
	var refused := true
	for a in derived:
		if ws.change_attribute(ids[0], a, -10.0) != -1.0:
			refused = false
	_check("change_attribute refuses derived attributes and changes nothing", refused and ws.checksum() == start_checksum)

	# 2. Extreme changes: drive one country to 0 and 100 on everything.
	for id in [ids[0], ids[ids.size() / 2], ids[ids.size() - 1]]:
		var s = ws.get_country(id)
		var saved: Dictionary = s.to_dict()
		for extreme in [-1000.0, 1000.0]:
			for a in attrs:
				if not derived.has(a):
					ws.change_attribute(id, a, extreme)
			var changed := _diff(base, _snapshot(ws, attrs))
			var foreign := changed.filter(func(k): return not k.begins_with(id + "."))
			_check("%s pushed to %s on all 14: no other country affected" % [id, "0" if extreme < 0 else "100"], foreign.is_empty(), str(foreign.slice(0, 5)))
		for a in attrs:
			s.set(a, saved[String(a)])

	# 3. Lists handed out are copies.
	var copy_ids: PackedStringArray = ws.get_country_ids()
	copy_ids[0] = "EDITED"
	copy_ids.append("EXTRA")
	var copy_all: Array = ws.get_all()
	copy_all.clear()
	_check("editing get_country_ids()/get_all() results doesn't change the world",
		ws.get_country_ids() == ids and ws.get_all().size() == ids.size() and ws.checksum() == start_checksum)
	var uniq := {}
	for s in ws.get_all():
		uniq[s.get_instance_id()] = true
	_check("every country has its own CountryState object", uniq.size() == ids.size())

	# 4. Through the real interface: the Power debug item, once per country.
	var main: Control = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(main)
	await process_frame
	var map: Control = main.get_node("DisplayArea/WorldView/WorldMap")
	var btn: Button = main.find_child("DebugPowerButton", true, false)
	var ui_leaks := []
	for id in ids:
		map.select_region(id)
		await process_frame
		var before := _snapshot(ws, attrs)
		btn.pressed.emit()
		var changed := _diff(before, _snapshot(ws, attrs))
		if changed.size() > 1 or (changed.size() == 1 and changed[0] != "%s.infrastructure_health" % id):
			ui_leaks.append("%s button changed %s" % [id, changed])
	_check("Power debug item on each of %d countries changed only that country's infrastructure health (derived from its sectors)" % ids.size(), ui_leaks.is_empty(), str(ui_leaks.slice(0, 5)))
	ws.reset()
	_check("reset restores the seeded world", ws.checksum() == start_checksum)

	print("RESULT: %s (%d checks)" % ["all passed" if _fails == 0 else "%d failed" % _fails, _checks])
	quit(0 if _fails == 0 else 1)
