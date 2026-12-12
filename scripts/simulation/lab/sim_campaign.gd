extends RefCounted
## One automated campaign for the Simulation Laboratory (Phase 21, Step 403):
## the whole game simulation, no interface, played by an automated player
## from a fresh start until an ending (or the day limit). Used in-process by
## tests and by the headless worker (scripts/tools/sim_lab_cli.gd), which runs
## with Godot's --headless flag so nothing is rendered.
##
## spec: {"seed", "difficulty", "archetype", "playstyle", "max_days"}
## Returns a record: the spec plus "start", "outcome" (id or "unfinished"),
## "kind", "days", "hours", "purchases" [{id, hour, day}], "ability_uses",
## "decisions", "final" {statistics}, "errors", "wall_ms".

const AUTO_PLAYER := preload("res://scripts/simulation/lab/auto_player.gd")
const DIAGNOSTICS := preload("res://scripts/simulation/lab/sim_diagnostics.gd")


## Silences per-hour console output (it dominates the run time). Called again
## after new_game(): SimClock.reset() reloads its config, which switches the
## hourly clock lines back on.
static func quiet(root: Window) -> void:
	root.get_node("SimClock").print_each_hour = false
	load("res://config/player_config.tres").print_history = false
	load("res://config/intel_config.tres").print_notifications = false
	var audio := root.get_node_or_null("AudioManager")
	if audio:
		audio.suppress(true)   # Phase 22: campaigns run silently


static func run(spec: Dictionary, root: Window = null) -> Dictionary:
	if root == null:
		root = (Engine.get_main_loop() as SceneTree).root
	var t0 := Time.get_ticks_msec()
	var seed_value := int(spec.get("seed", 1))
	var max_days := int(spec.get("max_days", 400))
	var rec := spec.duplicate(true)
	rec.merge({"start": "", "outcome": "unfinished", "kind": "", "days": 0, "hours": 0, "purchases": [], "ability_uses": {}, "decisions": 0, "final": {}, "errors": []}, true)
	quiet(root)
	var clock: Node = root.get_node("SimClock")
	var gom: Node = root.get_node("GameOutcomeManager")
	var ev: Node = root.get_node("EventManager")
	var player: Node = root.get_node("Player")
	var bot = AUTO_PLAYER.new(String(spec.get("playstyle", "random")), seed_value, root)
	if not bot.is_valid():
		rec.errors.append("unknown playstyle '%s'" % spec.get("playstyle", ""))
		return rec
	gom.new_game(seed_value)
	quiet(root)
	ev.load_file(ev.PATH)
	root.get_node("SaveManager").arm_autosave(false)
	if not root.get_node("Difficulty").set_difficulty(String(spec.get("difficulty", "normal"))):
		rec.errors.append("unknown difficulty '%s'" % spec.get("difficulty", ""))
	if not root.get_node("Archetypes").set_archetype(String(spec.get("archetype", "")), seed_value):
		rec.errors.append("unknown archetype '%s'" % spec.get("archetype", ""))
	rec.start = bot.choose_start()
	player.choose_starting_country(rec.start)
	clock.set_paused(true)
	var diag = null
	if spec.get("diagnostics", false):
		diag = DIAGNOSTICS.new(root)
		bot.diag = diag
		diag.begin()
	var stuck := 0
	while not gom.is_over() and clock.day <= max_days:
		var tb := Time.get_ticks_usec()
		bot.act()
		if diag:
			diag.time_block("automated player", Time.get_ticks_usec() - tb)
		clock.set_paused(false)
		var moved: int = clock.advance_hours(1)
		clock.set_paused(true)
		if moved == 0:
			bot._resolve_decisions()
			stuck += 1
			if stuck > 5:
				rec.errors.append("stuck on Day %d: the clock is held by %s" % [clock.day, str(clock._holds.keys())])
				break
		else:
			stuck = 0
		if clock.hour == 0:
			if diag:
				diag.daily()
			var bad := find_invalid(root)
			if not bad.is_empty():
				rec.errors.append("Day %d: %s" % [clock.day, bad])
				break
	if diag:
		diag.finish()
		rec.diagnostics = diag.summary()
	if gom.is_over():
		rec.outcome = String(gom.outcome.id)
		rec.kind = String(gom.outcome.kind)
	rec.days = clock.day
	rec.hours = clock.get_total_hours()
	rec.purchases = bot.purchases
	rec.ability_uses = bot.ability_uses
	rec.decisions = bot.decisions
	var world: Node = root.get_node("WorldState")
	var os = root.get_node("Opposition").get_state()
	rec.final = {"global_collapse": world.get_global_collapse(), "global_ai_influence": world.get_global_ai_influence(),
		"trace": os.trace_progress, "alert_stage": os.alert_stage, "integrity": player.get_integrity_percent(),
		"exposure": player.get_state().exposure, "upgrades": root.get_node("Upgrades").get_owned_ids().size(),
		"score": int(gom.outcome.get("score", 0))}
	rec.wall_ms = Time.get_ticks_msec() - t0
	return rec


## The first non-finite number in the player's or opposition's state, "" if none.
static func find_invalid(root: Window) -> String:
	for pair in [["player", root.get_node("Player").get_state()], ["opposition", root.get_node("Opposition").get_state()]]:
		var st = pair[1]
		for p in st.get_property_list():
			if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.type == TYPE_FLOAT:
				var v: float = st.get(p.name)
				if is_nan(v) or is_inf(v):
					return "%s.%s is %s" % [pair[0], p.name, v]
	return ""
