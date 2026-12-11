extends RefCounted
## Diagnostic instrumentation for automated campaigns (Phase 21 audit).
## Switched on per campaign with spec "diagnostics": true. It only observes:
## it never changes the game. It records:
##   timeline      one snapshot per simulated day (influence, collapse chain,
##                 resources, trace, modifiers, sector effects)
##   checks        invariant violations found while the campaign runs:
##                   transaction   a purchase / ability spent a different amount than it costs
##                   refused       an action the game said was legal was then refused
##                   collapse      Global Collapse disagrees with its regional statistics
##                   modifier      duplicate / leftover / expired-but-present modifiers
##                   effect        expired sector effects still active
##                   reset         a value went back unexpectedly (upgrades lost, initial collapse moved)
##                   numeric       NaN / infinity in country statistics
##   timing        milliseconds per hourly system (every SimClock.sim_tick listener),
##                 the automated player and the daily checks
## Each kind of check is recorded at most MAX_PER_KIND times (with a count).

const MAX_PER_KIND := 8
const EPS := 0.0001

var timeline: Array = []
var checks: Array = []          # {"kind", "day", "text"}
var check_counts := {}          # kind -> number found
var timing := {}                # system name -> ms
var ability_spend := {}         # id -> {"uses", "data", "compute", "energy"}

var _root: Window
var _world: Node
var _player: Node
var _opp: Node
var _up: Node
var _mods: Node
var _clock: Node
var _hourly: Array = []         # [[Callable, name]]
var _daily: Array = []
var _last_owned := 0
var _initial_raw := 0.0


func _init(root: Window) -> void:
	_root = root
	_world = root.get_node("WorldState")
	_player = root.get_node("Player")
	_opp = root.get_node("Opposition")
	_up = root.get_node("Upgrades")
	_mods = root.get_node("Modifiers")
	_clock = root.get_node("SimClock")


## Called once the campaign is set up (after new_game and the starting country).
func begin() -> void:
	_initial_raw = _world.get_initial_raw_collapse()
	_last_owned = _up.get_owned_ids().size()
	_install_timing()


func finish() -> void:
	_remove_timing()


func record(kind: String, text: String) -> void:
	check_counts[kind] = int(check_counts.get(kind, 0)) + 1
	if check_counts[kind] <= MAX_PER_KIND:
		checks.append({"kind": kind, "day": _clock.day, "text": text})


func time_block(name: String, usec: int) -> void:
	timing[name] = float(timing.get(name, 0.0)) + usec / 1000.0


# --- Timing: every hourly listener is called by us, in the same order ---------

func _install_timing() -> void:
	for pair in [[_clock.sim_tick, _hourly, "_timed_hour"], [_clock.sim_day_tick, _daily, "_timed_day"]]:
		var sig: Signal = pair[0]
		for c in sig.get_connections():
			var cb: Callable = c.callable
			var obj = cb.get_object()
			var nm := "%s.%s" % [(obj.name if obj is Node else obj.get_class()) if obj else "?", cb.get_method()]
			pair[1].append([cb, nm])
			sig.disconnect(cb)
		sig.connect(Callable(self, pair[2]))


func _remove_timing() -> void:
	for pair in [[_clock.sim_tick, _hourly, "_timed_hour"], [_clock.sim_day_tick, _daily, "_timed_day"]]:
		var sig: Signal = pair[0]
		if sig.is_connected(Callable(self, pair[2])):
			sig.disconnect(Callable(self, pair[2]))
		for e in pair[1]:
			if not sig.is_connected(e[0]):
				sig.connect(e[0])
		pair[1].clear()


func _timed_hour(day: int, hour: int, total: int) -> void:
	for e in _hourly:
		var t := Time.get_ticks_usec()
		e[0].call(day, hour, total)
		time_block(e[1], Time.get_ticks_usec() - t)


func _timed_day(day: int) -> void:
	for e in _daily:
		var t := Time.get_ticks_usec()
		e[0].call(day)
		time_block(e[1], Time.get_ticks_usec() - t)


# --- Transactions (called by the automated player) ---------------------------

func resources() -> Dictionary:
	var s = _player.get_state()
	return {"data": s.data, "compute": s.compute, "energy": s.energy, "exposure": s.exposure}


func check_purchase(id: String, price: float, before: Dictionary, ok: bool, was_legal: bool) -> void:
	if not ok:
		if was_legal:
			record("refused", "upgrade %s was legal and affordable (%.2f Data of %.2f) but purchase() refused it" % [id, price, before.data])
		return
	var spent: float = before.data - _player.get_state().data
	if absf(spent - price) > 0.01:
		record("transaction", "upgrade %s costs %.2f Data but %.2f was taken" % [id, price, spent])


func check_ability(id: String, costs: Dictionary, gains: Dictionary, before: Dictionary, ok: bool) -> void:
	if not ok:
		record("refused", "ability %s had no problems but use() refused it" % id)
		return
	var after := resources()
	var e: Dictionary = ability_spend.get(id, {"uses": 0, "data": 0.0, "compute": 0.0, "energy": 0.0})
	e.uses += 1
	for r in ["data", "compute", "energy"]:
		var spent: float = before[r] - after[r]
		e[r] += spent
		var expected: float = float(costs.get(r, 0.0)) - float(gains.get(r, 0.0))
		# a gain can be cut by the resource's cap, so only spending MORE than the cost is wrong
		if spent - expected > 0.01 or (gains.get(r, 0.0) == 0.0 and absf(spent - expected) > 0.01):
			record("transaction", "ability %s: %s cost %.2f (gain %.2f) but changed by %.2f" % [id, r, costs.get(r, 0.0), gains.get(r, 0.0), -spent])
	ability_spend[id] = e


# --- Daily snapshot and invariants ------------------------------------------

func daily() -> void:
	var t := Time.get_ticks_usec()
	var ids: PackedStringArray = _world.get_country_ids()
	var cfg: Resource = _world.load_crisis_config()
	var stab_attr: StringName = _world.stability_attribute()
	var n := float(ids.size())
	var stab := 0.0
	var press := 0.0
	var infra := 0.0
	var min_infra := 100.0
	var target := 0.0
	var influenced := 0
	var full := 0
	var effects := 0
	var stages := {}
	var recomputed := 0.0
	var weights := 0.0
	var weight_attr: StringName = load("res://config/global_stats_config.tres").weight_attribute
	for id in ids:
		var c = _world.get_country(id)
		var st: float = c.get(stab_attr)
		stab += st
		press += c.crisis_pressure
		target += _world.get_target_crisis_pressure(id)
		var ih: float = _world.get_infrastructure_health(id)
		infra += ih
		min_infra = minf(min_infra, ih)
		if absf(ih - c.infrastructure_health) > EPS:
			record("collapse", "%s stored infrastructure_health %.3f but its sectors give %.3f" % [id, c.infrastructure_health, ih])
		var inf: float = c.ai_influence
		if inf > 0.0:
			influenced += 1
		if inf >= 100.0:
			full += 1
		stages[c.crisis_stage] = int(stages.get(c.crisis_stage, 0)) + 1
		for v in [st, c.crisis_pressure, inf, ih]:
			if is_nan(v) or is_inf(v):
				record("numeric", "%s has a non-finite statistic" % id)
		for sid in c.get_sector_ids():
			var s = c.get_sector(sid)
			effects += s.active_effects.size()
			for e in s.active_effects:
				if e.remaining_ticks <= 0:
					record("effect", "%s %s: effect %s has %d ticks left but is still active" % [id, sid, e.effect_id, e.remaining_ticks])
		# independent recalculation of the country's collapse score
		var score: float
		if _world.is_collapse_stage(c.crisis_stage):
			score = clampf(cfg.collapsed_country_score, 0.0, 100.0)
		else:
			var wi: float = maxf(0.0, cfg.collapse_instability_weight)
			var wp: float = maxf(0.0, cfg.collapse_pressure_weight)
			score = clampf((wi * (100.0 - st) + wp * c.crisis_pressure) / (wi + wp), 0.0, 100.0) if wi + wp > 0.0 else 0.0
		var w: float = float(c.get(weight_attr))
		recomputed += score * w
		weights += w
	recomputed = recomputed / weights if weights > 0.0 else 0.0
	var raw: float = _world.get_raw_global_collapse()
	if absf(raw - recomputed) > 0.01:
		record("collapse", "raw Global Collapse %.3f but the regional statistics give %.3f" % [raw, recomputed])
	if absf(_world.get_initial_raw_collapse() - _initial_raw) > EPS:
		record("reset", "the campaign's starting collapse moved from %.3f to %.3f" % [_initial_raw, _world.get_initial_raw_collapse()])
	var owned: int = _up.get_owned_ids().size()
	if owned < _last_owned:
		record("reset", "owned upgrades fell from %d to %d" % [_last_owned, owned])
	_last_owned = owned
	_check_modifiers()
	var s = _player.get_state()
	var os = _opp.get_state()
	timeline.append({
		"day": _clock.day,
		"influence": _world.get_global_ai_influence(), "influenced": influenced, "full": full,
		"collapse": _world.get_global_collapse(), "raw_collapse": raw,
		"stability": stab / n, "pressure": press / n, "target_pressure": target / n,
		"infra": infra / n, "min_infra": min_infra, "effects": effects,
		"stages": stages, "meter": _world.get_meter("strategic_crisis"),
		"data": s.data, "compute": s.compute, "energy": s.energy, "integrity": _player.get_integrity_percent(), "exposure": s.exposure,
		"trace": os.trace_progress, "alert": os.alert_stage, "budget": os.defense_budget,
		"upgrades": owned, "sources": _mods.get_registered().size(),
		"stability_drain": _world.get_world_value("stability_drain", 0.0), "sector_decay": _world.get_world_value("sector_decay", 0.0),
	})
	time_block("diagnostics (daily checks)", Time.get_ticks_usec() - t)


func _check_modifiers() -> void:
	var reg: Array = _mods.get_registered()
	var by_source := {}
	for r in reg:
		by_source[r.source] = int(by_source.get(r.source, 0)) + 1
		if r.get("temporary", false) and int(r.get("hours_left", 0)) < 0:
			record("modifier", "temporary modifier from %s on %s has %d hours left" % [r.source, r.stat, r.hours_left])
	for id in _up.get_ids():
		var d = _up.get_definition(id)
		# "unlock" modifiers are not registered with the engine (Modifiers reads them from owned upgrades)
		var want: int = d.modifiers.filter(func(m): return String(m.get("operation", "")) != "unlock").size() if _up.get_level(id) > 0 and not _up.is_disabled(id) else 0
		var have: int = by_source.get(id, 0)
		if have != want:
			record("modifier", "upgrade %s (level %d) has %d registered modifiers, expected %d" % [id, _up.get_level(id), have, want])
	# the same (source, stat, kind, value, country) registered twice = a duplicate application
	var seen := {}
	for r in reg:
		var key := "%s|%s|%s|%s|%s" % [r.source, r.stat, r.kind, r.value, r.get("country", "")]
		if seen.has(key):
			record("modifier", "duplicate modifier: %s on %s (%s %s)" % [r.source, r.stat, r.kind, r.value])
		seen[key] = true


func summary() -> Dictionary:
	return {"timeline": timeline, "checks": checks, "check_counts": check_counts, "timing": timing, "ability_spend": ability_spend}
