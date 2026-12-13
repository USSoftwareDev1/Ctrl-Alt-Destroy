extends PanelContainer
## Intel screen: a detailed report on the opposition's active modifiers, e.g.
##   OPPOSITION INTEL REPORT
##   ALERT STAGE
##   Stage 1: Anomaly — Opposition research begins.
##   Defense Budget income ×1.25 (12.5 a day)
##   OPPOSITION TECHNOLOGIES (1)
##   Test: Improved Tracing — Trace rate +10%
##   ACTIVE MODIFIERS ON OPPOSITION STATISTICS
##   Trace rate: 0.05 → 0.055 per hour
##     +10%   Opposition upgrade: Test: Improved Tracing
## covering the current alert stage and its budget multiplier, every
## technology the opposition owns with its effects, and, for every statistic
## the opposition reads (stat registry read_by "Opposition"), its base value,
## its value now, and each active modifier with its source (the opposition's
## own upgrades, and anything of the player's that affects the opposition).
##
## Display only: rebuilt whenever modifiers, opposition upgrades, research, the
## alert stage or the game change, every simulated hour while it is shown, and
## when the Intel screen is shown; it changes nothing.

const INSPECTOR := preload("res://scripts/ui/debug_modifier_inspector.gd")

@export var heading_text: String = "OPPOSITION INTEL REPORT"
@export var section_color: Color = Color(0.24, 0.86, 0.95)
@export var value_color: Color = Color(1.0, 0.71, 0.28)
## Colour of the endgame countdown line.
@export var countdown_color: Color = Color(1.0, 0.33, 0.37)

var report: RichTextLabel

var _opp: Node
var _mods: Node


func _ready() -> void:
	if section_color.is_equal_approx(Color(0.24, 0.86, 0.95)):
		section_color = UiTokens.CYAN
	theme_type_variation = &"PromptPanel"
	mouse_filter = Control.MOUSE_FILTER_PASS
	report = RichTextLabel.new()
	report.name = "Report"
	report.bbcode_enabled = true
	report.fit_content = false
	report.scroll_active = true
	report.selection_enabled = true
	report.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Phase 23 look: a sunken dossier, Orbitron headings, readable body text
	var sb := UiTokens.box(UiTokens.PANEL_SUNKEN, UiTokens.LINE, 1, UiTokens.CUT, 22)
	sb.border_width_top = 2
	sb.border_color = Color(UiTokens.CYAN.r, UiTokens.CYAN.g, UiTokens.CYAN.b, 0.45)
	add_theme_stylebox_override(&"panel", sb)
	report.add_theme_font_override(&"normal_font", UiTokens.font("ui_medium"))
	report.add_theme_font_override(&"bold_font", UiTokens.font("display"))
	report.add_theme_font_size_override(&"normal_font_size", UiTokens.fs(16))
	report.add_theme_font_size_override(&"bold_font_size", UiTokens.fs(14))
	report.add_theme_color_override(&"default_color", UiTokens.TEXT)
	report.add_theme_constant_override(&"line_separation", 4)
	add_child(report)
	_opp = get_node_or_null(^"/root/Opposition")
	_mods = get_node_or_null(^"/root/Modifiers")
	if _opp:
		_opp.upgrade_changed.connect(func(_i, _o): refresh())
		_opp.alert_stage_changed.connect(func(_a, _b): refresh())
		_opp.opposition_reset.connect(refresh)
		_opp.research_started.connect(func(_i): refresh())
		_opp.research_completed.connect(func(_i): refresh())
		_opp.capability_activated.connect(func(_c, _r, _l): refresh())
		_opp.capability_ended.connect(func(_c, _r): refresh())
		_opp.countdown_started.connect(func(_c, _h): refresh())
		_opp.countdown_completed.connect(func(_c): refresh())
		_opp.ability_used.connect(func(_a, _s): refresh())
		_opp.ability_effect_ended.connect(func(_a): refresh())
	if _mods:
		_mods.modifiers_changed.connect(refresh)
	var ev := get_node_or_null(^"/root/EventManager")
	if ev and ev.has_signal("leak_changed"):
		ev.leak_changed.connect(func(_l): refresh())
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		# research progress moves every simulated hour; only redrawn while shown
		clock.sim_tick.connect(func(_d, _h, _t): if is_visible_in_tree(): refresh())
	visibility_changed.connect(func(): if is_visible_in_tree(): refresh())
	refresh()


## Rebuilds the report.
func refresh() -> void:
	if report:
		report.text = build_report()


## The report as BBCode text.
func build_report() -> String:
	var lines := PackedStringArray()
	lines.append("[b][font_size=18][color=#%s]%s[/color][/font_size][/b]" % [UiTokens.TEXT_BRIGHT.to_html(false), heading_text])
	if _opp == null or _opp.get_state() == null:
		lines.append("No opposition data.")
		return "\n".join(lines)
	var st = _opp.get_state()
	# The endgame countdown, first and in red while it runs
	var cd_left: int = _opp.get_endgame_hours_left()
	if cd_left >= 0:
		lines.append("")
		var cdef: Dictionary = {}
		for uid in _opp.get_upgrade_ids():
			if _opp.get_countdown_definition(uid).get("id", "") == _opp.ENDGAME_COUNTDOWN_ID:
				cdef = _opp.get_countdown_definition(uid)
		var nm: String = String(cdef.get("name", "Final Intervention")).to_upper()
		if cd_left > 0:
			lines.append("[color=#%s][b]⚠ %s: %d d %d h REMAINING[/b][/color]" % [countdown_color.to_html(false), nm, cd_left / 24, cd_left % 24])
		else:
			lines.append("[color=#%s][b]⚠ %s: COUNTDOWN COMPLETE (0 h)[/b][/color]" % [countdown_color.to_html(false), nm])
	# Alert stage
	lines.append("")
	lines.append(_section("ALERT STAGE"))
	var stage: int = st.alert_stage
	var stages: Array = _opp.get_alert_stages()
	var desc: String = stages[stage].description if stage < stages.size() else ""
	lines.append("Stage %d: %s — %s" % [stage, _opp.get_alert_stage_name(), desc])
	lines.append("Defense Budget income %s (%s a day)" % [_val("×" + _num(_opp.get_budget_multiplier())), _num(_opp.get_daily_budget())])
	# Technologies
	lines.append("")
	var owned: PackedStringArray = st.owned_upgrades
	lines.append(_section("OPPOSITION TECHNOLOGIES (%d)" % owned.size()))
	if owned.is_empty():
		lines.append("None acquired yet.")
	for id in owned:
		var d = _opp.get_upgrade_definition(id)
		if d == null:
			continue
		var fx := PackedStringArray()
		for m in d.modifiers:
			fx.append("%s %s" % [_stat_name(String(m.get("target", ""))), _effect(String(m.get("operation", "")), float(m.get("value", 0.0)))])
		var cap: Dictionary = _opp.get_capability(id)
		if not cap.is_empty():
			var where: String = {"most_influenced_region": "in the most influenced region", "most_damaged_region": "in the most damaged region", "player_ai": "on your AI"}.get(cap.target, "")
			fx.append("recurring: every %d h, %s %s for %d h" % [cap.interval_hours, _opp.describe_capability_effects(cap), where, cap.duration_hours])
		var cdn: Dictionary = _opp.get_countdown_definition(id)
		if not cdn.is_empty():
			fx.append("starts a %d-day endgame countdown" % (cdn.hours / 24) if cdn.hours % 24 == 0 else "starts a %d h endgame countdown" % cdn.hours)
		lines.append("%s — %s" % [d.name, ", ".join(fx) if not fx.is_empty() else "no modifiers"])
	# Research in progress
	lines.append("")
	lines.append(_section("RESEARCH"))
	var active: String = _opp.get_active_research()
	if active == "":
		lines.append("Not researching anything.")
	else:
		var ad = _opp.get_upgrade_definition(active)
		var left: float = _opp.get_research_hours_left()
		lines.append("Researching %s — %s complete, %s" % [ad.name if ad else active, _val("%d%%" % int(floor(st.research_progress))), "stalled" if is_inf(left) else "about %d h left" % int(ceil(left - 1e-6))])
	# Leaked intelligence (Step 311), newest first
	lines.append_array(leaked_intelligence_lines())
	# Recurring capabilities
	var caps: Array = _opp.get_owned_capabilities()
	if not caps.is_empty():
		lines.append("")
		lines.append(_section("OPPOSITION CAPABILITIES"))
		for entry in caps:
			var cap: Dictionary = entry.capability
			if _opp.is_capability_active(cap.id):
				var info: Dictionary = st.active_capabilities[cap.id]
				lines.append("%s — %s: %s, %s left" % [cap.name, _val("ACTIVE"), info.region, _val("%d h" % _opp.get_capability_hours_left(cap.id))])
				if cap.target == "player_ai":
					var ab := get_node_or_null(^"/root/Abilities")
					var nm2: String = ab.get_ai_status_definition(String(cap.ai_status_effect)).get("name", cap.ai_status_effect) if ab else String(cap.ai_status_effect)
					lines.append("    %s on your AI: %s (Memory Purge can remove it)" % [nm2, _opp.describe_capability_effects(cap)])
				else:
					var names := PackedStringArray()
					var intel := get_node_or_null(^"/root/Intel")
					for cid in info.countries:
						names.append(intel.country_name(cid) if intel else String(cid))
					lines.append("    %s in %s" % [_opp.describe_capability_effects(cap), ", ".join(names)])
				lines.append("    next activation in %d h" % _opp.get_capability_cooldown(cap.id))
			else:
				var cd: int = _opp.get_capability_cooldown(cap.id)
				var waiting: String = {"most_influenced_region": "ready (waiting for a region with AI influence)", "most_damaged_region": "ready (waiting for a damaged region)"}.get(cap.target, "ready")
				lines.append("%s — %s" % [cap.name, waiting if cd <= 0 else "next activation in %d h" % cd])
	# Active abilities
	if not _opp.get_ability_ids().is_empty():
		lines.append("")
		var reserve: float = _opp.get_research_reserve()
		lines.append(_section("OPPOSITION ABILITIES") + ("   (Defense Budget %s, %s set aside for queued research)" % [_num(st.defense_budget), _num(reserve)] if reserve > 0.0 else "   (Defense Budget %s)" % _num(st.defense_budget)))
		for aid in _opp.get_ability_ids():
			var ad: Dictionary = _opp.get_ability_definition(aid)
			var left_h: int = _opp.get_ability_hours_left(aid)
			var status: String
			if left_h > 0:
				status = _val("ACTIVE, %d h left" % left_h)
			else:
				var why: PackedStringArray = _opp.get_ability_blockers(aid)
				status = "ready" if why.is_empty() else "; ".join(why)
			var unl: String = ""
			if _opp.has_method("is_event_unlocked") and _opp.is_event_unlocked(aid):
				var u: Dictionary = _opp.get_event_unlocks()[aid]
				unl = "   [unlocked by %s, %s]" % [u.event, u.time]
			lines.append("%s (%s Defense Budget, cooldown %d h) — %s%s" % [ad.name, _num(ad.cost), ad.cooldown_hours, status, unl])
	# Active modifiers on the opposition's statistics
	lines.append("")
	lines.append(_section("ACTIVE MODIFIERS ON OPPOSITION STATISTICS"))
	var any := false
	for s in opposition_stats():
		var mods: Array = _active_modifiers(s)
		if mods.is_empty():
			continue
		any = true
		var base := _base_value(s)
		lines.append("%s: %s → %s%s%s" % [_stat_name(s), _num(base), _val(_num(_mods.get_value(s, base))), _unit(s), INSPECTOR.pending_suffix(s)])
		for m in mods:
			lines.append("    " + INSPECTOR.describe_modifier(m))
	if not any:
		lines.append("No active modifiers.")
	var adapt: float = _opp.get_adaptation()
	if adapt > 0.0:
		lines.append("    sectors adapt to repeated status effects %s as fast (the more a sector has adapted to an effect, the less that effect harms it)" % _val("×" + _num(1.0 + adapt / 100.0)))
	# The opposition's technologies acting on the player's AI
	lines.append("")
	lines.append(_section("OPPOSITION EFFECTS ON YOUR AI AND THE WORLD"))
	var own := opposition_stats()
	var hits := 0
	for s in _mods.get_inspection():
		if own.has(s.stat):
			continue
		var opp_mods: Array = s.modifiers.filter(func(m): return m.active and m.country == "" and String(m.source).begins_with("opposition:"))
		for m in opp_mods:
			lines.append("%s   %s%s" % [s.name, INSPECTOR.describe_modifier(m), INSPECTOR.pending_suffix(s.stat)])
			hits += 1
	if hits == 0:
		lines.append("None yet.")
	return "\n".join(lines)


## The Leaked Intelligence section (Step 311; empty until a leak): one entry
## per Government Research Leak, newest first, with when it was obtained and
## whether it is current, fulfilled (the technology was bought) or outdated
## (the opposition's plans changed). Snapshots: never recalculated.
func leaked_intelligence_lines() -> PackedStringArray:
	var out := PackedStringArray()
	var ev := get_node_or_null(^"/root/EventManager")
	if ev == null or not ev.has_method("get_leaks"):
		return out
	var leaks: Array = ev.get_leaks()
	if leaks.is_empty():
		return out
	leaks.reverse()
	out.append("")
	out.append(_section("LEAKED INTELLIGENCE"))
	for l in leaks:
		var state: String = {"current": _val("CURRENT"), "fulfilled": "FULFILLED (purchased %s)" % l.get("status_time", ""),
			"outdated": "OUTDATED (plans changed %s)" % l.get("status_time", ""), "none": "nothing found"}.get(l.status, l.status)
		out.append("%s — %s — %s" % [l.time, ev.leak_summary(l), state])
	return out


## Every statistic the opposition reads (stat registry read_by "Opposition"),
## in registry order.
func opposition_stats() -> PackedStringArray:
	var out := PackedStringArray()
	if _mods == null or _mods.registry == null:
		return out
	for id in _mods.registry.get_ids():
		var e: Dictionary = _mods.registry.get_stat(id)
		if "Opposition" in String(e.get("read_by", "")) or String(e.get("owner", "")) == "Opposition":
			out.append(id)
	return out


func _active_modifiers(stat: String) -> Array:
	for s in _mods.get_inspection():
		if s.stat == stat:
			return s.modifiers.filter(func(m): return m.active and m.country == "")
	return []


## The value a statistic starts from before modifiers.
func _base_value(stat: String) -> float:
	match stat:
		"trace_rate": return _opp.get_trace_base_rate()
		"coalition_unity": return _opp.get_state().coalition_unity
		"recovery_efficiency": return _opp.get_state().recovery_efficiency
		"adaptation": return _opp.get_state().adaptation
		"opposition_resistance": return 0.0
		_: 
			var b = _mods.get_base(stat)
			return float(b) if b != null else 1.0


func _unit(stat: String) -> String:
	return " per hour" if stat == "trace_rate" else ""


func _stat_name(stat: String) -> String:
	return _mods.get_label(stat) if _mods else stat


func _effect(op: String, v: float) -> String:
	match op:
		"percent": return ("+" if v >= 0 else "") + _num(v) + "%"
		"multiply": return "×" + _num(v)
		_: return ("+" if v >= 0 else "") + _num(v)


func _section(t: String) -> String:
	return "[b][color=#%s]%s[/color][/b]" % [section_color.to_html(false), t]


func _val(t: String) -> String:
	return "[color=#%s]%s[/color]" % [value_color.to_html(false), t]


static func _num(v: float) -> String:
	var s := "%.4f" % v
	s = s.rstrip("0").rstrip(".")
	return "0" if s == "-0" else s


## The report as plain text (for tests).
func get_plain_text() -> String:
	return report.get_parsed_text()
