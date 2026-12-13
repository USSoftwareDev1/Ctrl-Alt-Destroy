extends PanelContainer
## Debug tool: lists every modifier the Modifiers engine currently holds, by
## statistic, with where each one comes from.
##
## UI only: everything shown comes from Modifiers.get_inspection(). For each
## statistic: its name and id, the combined flat (A), percentage (M) and
## multiplier (Q) of V = clamp((B + A)(1 + M)Q, L, U), and its limits; then
## one row per modifier: its value (as it counts now), its source (an upgrade,
## an ability, an AI status effect or a world event, by name), and, where
## they apply, its country, the hours left on a temporary one and its
## condition. A conditional modifier whose condition isn't met is listed as
## "(not met)" and doesn't count in the sums. The list updates whenever the
## modifiers change or simulated time passes. Hidden until the
## "DEBUG Modifiers" button opens it.

## Shown when nothing is registered.
@export var empty_text: String = "No active modifiers."
## Font size of the rows.
@export var row_font_size: int = 13
## How many opposition decisions and budget changes are listed.
@export var decision_rows: int = 8

var title_label: Label
var summary_label: Label
var rows: VBoxContainer

var _mods: Node
var _dirty := true


func _ready() -> void:
	theme_type_variation = &"DebugPanel"
	var opp_node := get_node_or_null(^"/root/Opposition")
	if opp_node:
		opp_node.decision_recorded.connect(func(_e): _dirty = true)
		opp_node.budget_changed.connect(func(_a, _b, _r): _dirty = true)
	_mods = get_node_or_null(^"/root/Modifiers")
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 8)
	add_child(box)
	title_label = Label.new()
	title_label.name = "Title"
	title_label.text = "Modifier inspector"
	title_label.theme_type_variation = &"DebugLabel"
	box.add_child(title_label)
	summary_label = Label.new()
	summary_label.name = "Summary"
	summary_label.theme_type_variation = &"AttributeName"
	box.add_child(summary_label)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	rows = VBoxContainer.new()
	rows.name = "Rows"
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override(&"separation", 1)
	scroll.add_child(rows)
	if _mods:
		_mods.modifiers_changed.connect(func(): _dirty = true)
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.time_changed.connect(func(_d, _h): _dirty = true)   # hours left
	visibility_changed.connect(func(): _dirty = true)


func _process(_delta: float) -> void:
	if visible and _dirty:
		refresh()


## Rebuilds the list from the engine.
func refresh() -> void:
	_dirty = false
	for r in rows.get_children():
		rows.remove_child(r)
		r.queue_free()
	var stats: Array = _mods.get_inspection() if _mods else []
	var n := 0
	for s in stats:
		n += s.modifiers.size()
	summary_label.text = "%d modifier%s on %d statistic%s" % [n, "" if n == 1 else "s", stats.size(), "" if stats.size() == 1 else "s"]
	if stats.is_empty():
		rows.add_child(_row(empty_text, true))
	for s in stats:
		rows.add_child(_row(describe_stat(s) + pending_suffix(s.stat), false))
		for m in s.modifiers:
			rows.add_child(_row("    " + describe_modifier(m), not m.active))
		for g in _mods.get_group_combinations():
			if g.stat == s.stat:
				rows.add_child(_row("    " + describe_group(g), false))
	_add_event_rows()
	_add_malfunction_rows()
	_add_opposition_rows()


## AI malfunctions (Step 329): the chance now and how it is made up, the
## cooldown, and the latest occurrences.
func _add_malfunction_rows() -> void:
	for line in describe_malfunctions(decision_rows):
		rows.add_child(_row(line, false))


static func describe_malfunctions(limit: int = 10) -> PackedStringArray:
	var out := PackedStringArray()
	var root: Node = Engine.get_main_loop().root if Engine.get_main_loop() is SceneTree else null
	var p: Node = root.get_node_or_null(^"Player") if root else null
	if p == null or not p.has_method("get_malfunction_chance"):
		return out
	out.append("")
	out.append("AI MALFUNCTIONS")
	var s = p.get_state()
	out.append("    chance %s%% an hour = Volatility %s ÷ 100 × %s%% × modifier ×%s%s" % [_num(snappedf(p.get_malfunction_chance() * 100.0, 0.001)), _num(snappedf(s.volatility, 0.01)), _num(snappedf(p._config.malfunction_chance_at_full_volatility * 100.0, 0.01)), _num(snappedf(p.get_malfunction_multiplier(), 0.001)), "" if p.malfunction_cooldown <= 0 else "   (cooldown %d h: none until then)" % p.malfunction_cooldown])
	var hist: Array = p.get_malfunction_history()
	hist.reverse()
	if hist.is_empty():
		out.append("    no malfunctions yet")
	for h in hist.slice(0, limit):
		out.append("    %s  Volatility %s, Integrity %s%%, chance %s%%, rolled %s" % [h.time, _num(snappedf(h.volatility, 0.01)), _num(snappedf(h.integrity, 0.1)), _num(snappedf(h.chance * 100.0, 0.001)), _num(snappedf(h.roll, 0.0001))])
	return out


## A stacking group's combined multiplier, before and after its limit, e.g.
## "= status group in United States: ×0.459 combined → ×0.5 after limit
## [0.5–2] (3 sources)".
static func describe_group(g: Dictionary) -> String:
	var where: String = (" in " + _country_name(g.country)) if g.country != "" else " world-wide"
	var lim: String = "no limit" if g.min == null else "limit [%s–%s]" % [_num(g.min), _num(g.max)]
	var after: String = "→ ×%s after %s" % [_num(snappedf(g.clamped, 0.001)), lim]
	if is_equal_approx(g.raw, g.clamped):
		after = "(within %s)" % lim
	return "= %s group%s: ×%s combined %s (%d source%s)" % [g.group, where, _num(snappedf(g.raw, 0.001)), after, g.sources.size(), "" if g.sources.size() == 1 else "s"]


## The opposition's decision log and latest Defense Budget changes (newest
## first), below the modifiers.
## The random events (Step 297): the latest daily check (each event's
## successful rolls and actual occurrences) and the latest occurrences.
func _add_event_rows() -> void:
	var ev: Node = get_node_or_null(^"/root/EventManager")
	if ev == null:
		return
	rows.add_child(_row("", true))
	var last: Dictionary = ev.get_last_evaluation()
	rows.add_child(_row("RANDOM EVENTS (%s)" % ("not checked yet" if last.is_empty() else "Day %d check" % last.day), false))
	for line in describe_event_check(last, ev):
		rows.add_child(_row("    " + line, false))
	rows.add_child(_row("FOLLOW-UP EVENTS (pending)", false))
	var pend: Array = ev.get_scheduled()
	if pend.is_empty():
		rows.add_child(_row("    none", true))
	for f in pend:
		rows.add_child(_row("    " + describe_follow_up(f), false))
	rows.add_child(_row("FOLLOW-UP EVENTS (completed and cancelled, latest first)", false))
	var flog: Array = ev.get_follow_up_log()
	flog.reverse()
	if flog.is_empty():
		rows.add_child(_row("    none yet", true))
	for f in flog.slice(0, decision_rows):
		rows.add_child(_row("    " + describe_follow_up(f), f.outcome != "occurred"))
	var hist: Array = ev.get_history()
	hist.reverse()
	rows.add_child(_row("RANDOM EVENTS (latest occurrences)", false))
	if hist.is_empty():
		rows.add_child(_row("    none yet", true))
	for h in hist.slice(0, decision_rows):
		rows.add_child(_row("    " + describe_occurrence(h), false))
	rows.add_child(_row("STATUS SHARES OF WORLD-WIDE EFFECTS (each country's contribution)", false))
	var sh := describe_share_contributions(decision_rows)
	if sh.is_empty():
		rows.add_child(_row("    none", true))
	for line in sh:
		rows.add_child(_row("    " + line, false))
	rows.add_child(_row("INFLUENCE GENERATION BY COUNTRY (each contribution)", false))
	var ig := describe_country_contributions("influence_generation", decision_rows)
	if ig.is_empty():
		rows.add_child(_row("    none: ×1 everywhere", true))
	for line in ig:
		rows.add_child(_row("    " + line, false))
	rows.add_child(_row("EVENT MODIFIERS BY COUNTRY (base → modified, time left)", false))
	var em := describe_event_country_modifiers(decision_rows)
	if em.is_empty():
		rows.add_child(_row("    none active", true))
	for line in em:
		rows.add_child(_row("    " + line, false))


## The world-wide status effects (global_share columns: Research →
## research_efficiency, Upkeep → upkeep) and what each country adds: one
## modifier per effect for the whole world, the sum of every country's
## (combined multiplier − 1) ÷ number of countries, e.g.
## "Research → Research efficiency: +0.25% world-wide (1 country)" then
## "    Japan: Quarantine ×1.15 → +0.25%". At most `limit` countries per effect.
static func describe_share_contributions(limit: int = 10) -> PackedStringArray:
	var out := PackedStringArray()
	var root: Node = Engine.get_main_loop().root if Engine.get_main_loop() is SceneTree else null
	var world: Node = root.get_node_or_null(^"WorldState") if root else null
	var si: Node = root.get_node_or_null(^"StatusInteractions") if root else null
	var mods: Node = root.get_node_or_null(^"Modifiers") if root else null
	if world == null or si == null:
		return out
	var ids: PackedStringArray = world.get_country_ids()
	var total := {}
	for m in world.get_status_share_modifier_list():
		total[m.effect] = float(m.value)
	for eid in si.get_effect_ids():
		var target: String = si.get_effect_target(eid)
		if target == "" or si.get_effect_scope(eid) != "global_share":
			continue
		var parts := PackedStringArray()
		for cid in ids:
			var st: PackedStringArray = world.get_country_statuses(cid)
			if st.is_empty():
				continue
			var counts := {}
			for sid in st:
				counts[sid] = world.get_status_stacks(cid, sid)
			var mult: float = si.get_stacked_multiplier(counts, eid)
			if is_equal_approx(mult, 1.0):
				continue
			var names := PackedStringArray()
			for sid in st:
				names.append("%s ×%s" % [si.get_status_name(sid), _num(snappedf(si.get_multiplier(sid, eid), 0.01))])
			parts.append("%s: %s → combined ×%s → %s%%" % [_country_name(cid), ", ".join(names), _num(snappedf(mult, 0.001)), _signed(snappedf(100.0 * (mult - 1.0) / ids.size(), 0.001))])
		if parts.is_empty():
			continue
		out.append("%s → %s: %s%% world-wide (%d countr%s)" % [si.get_effect_name(eid), mods.get_label(target) if mods else target, _signed(snappedf(float(total.get(eid, 0.0)), 0.001)), parts.size(), "y" if parts.size() == 1 else "ies"])
		for p in parts.slice(0, limit):
			out.append("    " + p)
		if parts.size() > limit:
			out.append("    … and %d more" % (parts.size() - limit))
	return out


## Every per-country contribution to one statistic (Step 314: statuses and
## events on influence_generation), per country: the final value, each
## modifier with its source and time left, then the status group's combined
## multiplier before and after its limit, e.g.
## "Japan: ×1 → ×0.455", "    −30%   Event: Digital Exodus (Japan)   in Japan   60 h left",
## "    ×0.65   Status: Quarantine (Japan) …", "    = status group in Japan: ×0.65 combined (within limit [0.5–2]) (1 source)".
## At most `limit` countries.
static func describe_country_contributions(stat: String, limit: int = 10) -> PackedStringArray:
	var out := PackedStringArray()
	var root: Node = Engine.get_main_loop().root if Engine.get_main_loop() is SceneTree else null
	var mods: Node = root.get_node_or_null(^"Modifiers") if root else null
	if mods == null:
		return out
	var by_c := {}
	for s in mods.get_inspection():
		if s.stat != stat:
			continue
		for m in s.modifiers:
			if m.country != "":
				by_c.get_or_add(m.country, []).append(m)
	var ids: Array = by_c.keys()
	for cid in ids.slice(0, limit):
		out.append("%s: ×1 → ×%s" % [_country_name(cid), _num(snappedf(mods.get_value_for(stat, cid, 1.0), 0.001))])
		for m in by_c[cid]:
			out.append("    " + describe_modifier(m))
		var g: Dictionary = mods.get_group_combination("status", stat, cid)
		if not g.is_empty() and not g.get("sources", []).is_empty():
			out.append("    " + describe_group(g))
	if ids.size() > limit:
		out.append("… and %d more" % (ids.size() - limit))
	return out


## Active per-country event modifiers (Steps 312–314), per statistic, e.g.
## "Crisis Pressure target (crisis_pressure_target): 59 countries" then
## "    France: base 12 → 22   +10   Event: Market Panic (France)   in France   60 h left".
## The base of crisis_pressure_target is the sectors' target; other stats ×1.
## At most `limit` countries per statistic.
static func describe_event_country_modifiers(limit: int = 10) -> PackedStringArray:
	var out := PackedStringArray()
	var root: Node = Engine.get_main_loop().root if Engine.get_main_loop() is SceneTree else null
	var mods: Node = root.get_node_or_null(^"Modifiers") if root else null
	var world: Node = root.get_node_or_null(^"WorldState") if root else null
	if mods == null:
		return out
	for s in mods.get_inspection():
		var by_c := {}
		for m in s.modifiers:
			if m.country != "" and String(m.source).begins_with("event:"):
				by_c.get_or_add(m.country, []).append(m)
		if by_c.is_empty():
			continue
		out.append("%s (%s): %d countr%s" % [s.name, s.stat, by_c.size(), "y" if by_c.size() == 1 else "ies"])
		var ids: Array = by_c.keys()
		for cid in ids.slice(0, limit):
			var base := 1.0
			var now: float
			if s.stat == "crisis_pressure_target" and world:
				base = world.get_base_target_crisis_pressure(cid)
				now = world.get_target_crisis_pressure(cid)
			else:
				now = mods.get_value_for(s.stat, cid, base)
			for m in by_c[cid]:
				out.append("    %s: base %s → %s   %s" % [_country_name(cid), _num(snappedf(base, 0.01)), _num(snappedf(now, 0.01)), describe_modifier(m)])
		if ids.size() > limit:
			out.append("    … and %d more" % (ids.size() - limit))
	return out


## The lines for one daily check, e.g. "Unrest (country): 59 rolled, 5
## succeeded (France, Japan, …), occurred in 3 of max 3 (France, …), 2
## cooling down" or "Solar Flare (global): rolled 0.42 vs 0.5 — occurred".
static func describe_event_check(last: Dictionary, ev: Node) -> PackedStringArray:
	var out := PackedStringArray()
	if last.is_empty():
		return out
	for n in ev.get_names():
		var d = ev.get_definition(n)
		if d.scope == "continent" and last.get("regional", {}).has(n):
			var cr: Dictionary = last.regional[n]
			out.append("%s (continent): %d rolled, occurred on %d of max %d%s" % [n, cr.rolled.size(), cr.occurred.size(), d.max_occurrences_per_day, "" if cr.cooling.is_empty() else ", cooling down: " + ", ".join(cr.cooling)])
			for cont in cr.rolled:
				out.append("    %s: %s × weighted factor %s = chance %s, rolled %s — %s" % [cont, _num(d.probability), _num(snappedf(cr.factors[cont], 0.001)), _num(snappedf(cr.chances[cont], 0.001)), _num(snappedf(cr.rolls[cont], 0.001)),
					("occurred (%d countries)" % cr.affected[cont].size()) if cont in cr.occurred else ("succeeded, not picked (limit)" if cont in cr.succeeded else "no")])
		elif last.get("regional", {}).has(n):
			var r: Dictionary = last.regional[n]
			out.append("%s (country): %d rolled, %d succeeded%s, occurred in %d of max %d%s%s" % [n, r.rolled.size(), r.succeeded.size(),
				"" if r.succeeded.is_empty() else " (%s)" % ", ".join(r.succeeded.map(_country_name)),
				r.occurred.size(), d.max_occurrences_per_day,
				"" if r.occurred.is_empty() else " (%s)" % ", ".join(r.occurred.map(_country_name)),
				"" if r.cooling.is_empty() else ", %d cooling down" % r.cooling.size()])
		elif n in last.get("cooling", []):
			out.append("%s (global): cooling down" % n)
		elif last.get("rolls", {}).has(n):
			var gi: Dictionary = last.get("global", {}).get(n, {"factor": 1.0, "chance": d.probability, "countries": []})
			out.append("%s (global): %s × %s %s = chance %s, rolled %s — %s" % [n, _num(d.probability), "weighted factor" if d.crisis_modifiers else "fixed (crisis modifiers off)", _num(snappedf(gi.factor, 0.001)), _num(snappedf(gi.chance, 0.001)), _num(snappedf(last.rolls[n], 0.001)),
				("occurred (%d countries)" % gi.countries.size()) if n in last.triggered else "no"])
		else:
			out.append("%s (global): not eligible" % n)
	return out


## One follow-up, e.g. "Day 14  Aftershock in France (follow-up of Quake
## on Day 11, chain 1, chance 0.6 rolled 0.21)" plus " — cancelled" etc.
static func describe_follow_up(f: Dictionary) -> String:
	var where := "worldwide" if f.scope == "global" else (("across " + String(f.continent)) if f.scope == "continent" else "in " + _country_name(String(f.country)))
	var s := "Day %d  %s %s (follow-up of %s on Day %d, chain %d, chance %s rolled %s)" % [f.due_day, f.event, where, f.parent, f.parent_day, f.depth, _num(snappedf(f.chance, 0.001)), _num(snappedf(f.roll, 0.001))]
	if f.has("outcome"):
		s += " — " + String(f.outcome) + ("" if f.outcome == "occurred" else " (Day %d)" % f.day)
	return s


## One occurrence, e.g. "Day 12  Unrest in France (rolled 0.031 vs 0.075)".
static func describe_occurrence(h: Dictionary) -> String:
	var where: String = ""
	if h.get("continent", "") != "":
		where = " across %s (%d countries)" % [h.continent, h.countries.size()]
	elif h.has("countries"):
		where = " worldwide (%d countries)" % h.countries.size()
	elif h.get("country", "") != "":
		where = " in " + _country_name(h.country)
	if h.has("follow_up_of"):
		return "Day %d  %s%s (follow-up of %s)" % [h.day, h.name, where, h.follow_up_of]
	if h.get("threshold", false):
		return "%s  %s%s (threshold reached, no roll)" % [h.get("time", "Day %d" % h.day), h.name, where]
	return "Day %d  %s%s (rolled %s vs %s)" % [h.day, h.name, where, _num(snappedf(h.roll, 0.001)), _num(snappedf(h.probability, 0.001))]


func _add_opposition_rows() -> void:
	var opp: Node = get_node_or_null(^"/root/Opposition")
	if opp == null or opp.get_state() == null:
		return
	var world: Node = get_node_or_null(^"/root/WorldState")
	if world and world.has_method("get_raw_global_collapse"):
		rows.add_child(_row("", true))
		rows.add_child(_row("GLOBAL COLLAPSE", false))
		rows.add_child(_row("    " + describe_collapse(world.get_raw_global_collapse(), world.get_initial_raw_collapse(), world.get_global_collapse()), false))
	rows.add_child(_row("", true))
	rows.add_child(_row("OPPOSITION DECISIONS (newest first)", false))
	var log: Array = opp.get_decision_log()
	if log.is_empty():
		rows.add_child(_row("    none yet", true))
	for e in log.slice(0, decision_rows):
		rows.add_child(_row("    " + describe_decision(e), e.outcome.begins_with("not")))
	rows.add_child(_row("OPPOSITION DEFENSE BUDGET (latest changes)", false))
	var hist: Array = opp.get_budget_history()
	hist.reverse()
	if hist.is_empty():
		rows.add_child(_row("    none yet", true))
	for h in hist.slice(0, decision_rows):
		rows.add_child(_row("    [%s]  %s  %s  → %s" % [h.time, _signed(h.change), h.reason, _num(h.balance)], false))


## The collapse row, e.g. "normalised 12.5%   raw 30.0%   campaign start (raw)
## 20.0%".
static func describe_collapse(raw: float, initial: float, normalised: float) -> String:
	return "normalised %s%%   raw %s%%   campaign start (raw) %s%%" % [_num(snappedf(normalised, 0.1)), _num(snappedf(raw, 0.1)), _num(snappedf(initial, 0.1))]


## One decision log line, e.g. "[Day 3, Hour 01]  ability  Trace Surge
## score 26.5: used".
static func describe_decision(e: Dictionary) -> String:
	return "[%s]  %s  %s  score %s: %s" % [e.time, e.kind, e.name, _num(e.score), e.outcome]


## The heading row of one statistic, e.g.
## "Max Compute (max_compute)   A +0   M +55%   Q ×1   [0–1000]".
static func describe_stat(s: Dictionary) -> String:
	var lim := "[%s–%s]" % ["−∞" if s.min == null else _num(s.min), "∞" if s.max == null else _num(s.max)]
	var line := "%s (%s)   A %s   M %s%%   Q ×%s   %s" % [s.name, s.stat, _signed(s.add), _signed(s.percent), _num(s.factor), lim]
	if s.unlocked:
		line += "   unlocked"
	return line


## One modifier row, e.g. "+20%   Upgrade: Neural Expansion",
## "×2   Ability: Resonance Burst   9 h left",
## "×0   Ability: Collective Mind   in South Asia   20 h left",
## "+50%   Upgrade: Risky Boost   while Exposure < 30% (not met)".
static func describe_modifier(m: Dictionary) -> String:
	var v: String
	match String(m.kind):
		"percent": v = _signed(m.value) + "%"
		"multiplier": v = "×" + _num(m.value)
		"bonus_scale": v = "bonus ×" + _num(m.value)
		"unlock": v = "unlocks"
		_: v = _signed(m.value)
	if m.count > 1:
		v += " (×%d)" % m.count
	if not is_equal_approx(float(m.get("amplified", 1.0)), 1.0):
		v += " (amplified ×%s)" % _num(float(m.amplified))
	var parts := PackedStringArray([v, source_name(String(m.source))])
	if m.country != "":
		parts.append("in " + _country_name(m.country))
	if m.temporary and m.hours_left > 0:
		parts.append("%d h left" % m.hours_left)
	if not m.condition.is_empty():
		parts.append(load("res://scripts/simulation/modifier_condition.gd").describe(m.condition) + ("" if m.active else " (not met)"))
	return "   ".join(parts)


## " (not active yet; pending: AI malfunction system)" for a stat no system
## reads yet (with the pending system if the registry names one); "" otherwise.
static func pending_suffix(stat: String) -> String:
	var root: Node = Engine.get_main_loop().root if Engine.get_main_loop() is SceneTree else null
	var mods: Node = root.get_node_or_null(^"Modifiers") if root else null
	if mods == null or mods.is_active(stat):
		return ""
	var pend: String = mods.registry.get_pending_system(stat) if mods.registry else ""
	return " (not active yet%s)" % ("; pending: " + pend if pend != "" else "")


## A source id as a readable name: "Upgrade: Neural Expansion",
## "Ability: Resonance Burst", "AI status: Overheating",
## "World event: Market Panic", "Synergy: …"; anything else as it is.
static func source_name(source: String) -> String:
	var root: Node = Engine.get_main_loop().root if Engine.get_main_loop() is SceneTree else null
	var up: Node = root.get_node_or_null(^"Upgrades") if root else null
	var ab: Node = root.get_node_or_null(^"Abilities") if root else null
	if up and up.has_upgrade(source):
		return "Upgrade: " + up.get_definition(source).name
	var p := source.split(":")
	if p.size() >= 2 and ab:
		match p[0]:
			"ability":
				var d = ab.get_definition(p[1])
				return "Ability: " + (d.name if d else p[1])
			"ai_status":
				return "AI status: " + ab.get_ai_status_definition(p[1]).get("name", p[1])
			"world_event":
				return "World event: " + ab.get_world_event_definition(p[1]).get("name", p[1])
	if p.size() >= 2 and p[0] == "crisis":
		var w: Node = root.get_node_or_null(^"WorldState") if root else null
		var c = w.get_country(p[1]) if w else null
		return "Crisis: %s (%s)" % [_country_name(p[1]), w.get_crisis_stage_name(c.crisis_stage) if c else "?"]
	if p.size() >= 2 and p[0] == "recovery":
		return "Recovering: " + _country_name(p[1])
	if p.size() >= 2 and p[0] == "event":
		return "Event: %s%s" % [p[1], "" if p.size() < 3 else " (%s)" % _country_name(p[2])]
	if p.size() >= 3 and p[0] == "status":
		var si: Node = root.get_node_or_null(^"StatusInteractions") if root else null
		var w4: Node = root.get_node_or_null(^"WorldState") if root else null
		var n: int = int(p[3]) if p.size() >= 4 else 1
		var nm: String = "Status: %s (%s)" % [si.get_status_name(p[2]) if si else p[2], _country_name(p[1])]
		if si and w4:
			var hrs: Array = w4.get_status_instance_hours(p[1], p[2])
			nm += "   instance %d of %d (max %d)" % [n, hrs.size(), si.get_max_stacks(p[2])]
			if n - 1 < hrs.size():
				nm += "   %d h left" % hrs[n - 1]
		return nm
	if p.size() >= 2 and p[0] == "status_share":
		var si2: Node = root.get_node_or_null(^"StatusInteractions") if root else null
		return "Statuses world-wide: " + (si2.get_effect_name(p[1]) if si2 else p[1])
	if p.size() >= 2 and p[0] == "crisis_share":
		var w2: Node = root.get_node_or_null(^"WorldState") if root else null
		for st in (w2.get_crisis_stages() if w2 else []):
			if st.id == p[1]:
				return "Regional crises: %s%% of countries %s or worse" % [str(snappedf(w2.get_crisis_share(st.stage) * 100.0, 0.1)).trim_suffix(".0"), st.name]
		return "Regional crises"
	if p.size() >= 2 and p[0] == "opposition_ability":
		var opp_a: Node = root.get_node_or_null(^"Opposition") if root else null
		return "Opposition ability: " + (opp_a.get_ability_definition(p[1]).get("name", p[1]) if opp_a else p[1])
	if p.size() >= 2 and p[0] == "opposition_capability":
		var opp_c: Node = root.get_node_or_null(^"Opposition") if root else null
		var nm := p[1]
		if opp_c:
			for uid in opp_c.get_upgrade_ids():
				var cap: Dictionary = opp_c.get_capability(uid)
				if cap.get("id", "") == p[1]:
					nm = cap.name
		return "Opposition capability: " + nm
	if p.size() >= 2 and p[0] == "opposition":
		var opp: Node = root.get_node_or_null(^"Opposition") if root else null
		var od = opp.get_upgrade_definition(p[1]) if opp else null
		return "Opposition upgrade: " + (od.name if od else p[1])
	if p.size() >= 2 and p[0] == "anti":
		var anti: Node = root.get_node_or_null(^"AntiSynergies") if root else null
		return "Conflict: " + (anti.get_definition(p[1]).get("name", p[1]) if anti else p[1])
	if p.size() >= 2 and p[0] == "synergy":
		var syn: Node = root.get_node_or_null(^"Synergies") if root else null
		return "Synergy: " + (syn.get_definition(p[1]).get("name", p[1]) if syn else p[1])
	return source


static func _country_name(id: String) -> String:
	var root: Node = Engine.get_main_loop().root if Engine.get_main_loop() is SceneTree else null
	var intel: Node = root.get_node_or_null(^"Intel") if root else null
	return intel.country_name(id) if intel else id


## The rows' texts, in order (for tests and tools).
func get_row_texts() -> Array:
	return rows.get_children().map(func(l): return l.text)


func _row(text: String, dim: bool) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = &"AttributeName" if dim else &"AttributeValue"
	l.add_theme_font_size_override(&"font_size", UiTokens.fs(row_font_size))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func _signed(v: float) -> String:
	return ("−" if v < 0.0 else "+") + _num(absf(v))


static func _num(v) -> String:
	var f := snappedf(float(v), 0.001)
	return str(int(f)) if f == roundf(f) else str(f)
