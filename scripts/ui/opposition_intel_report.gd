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
## Display only: rebuilt whenever modifiers, opposition upgrades, the alert
## stage or the game change, and when the Intel screen is shown; it changes
## nothing.

const INSPECTOR := preload("res://scripts/ui/debug_modifier_inspector.gd")

@export var heading_text: String = "OPPOSITION INTEL REPORT"
@export var section_color: Color = Color(0.62, 0.64, 0.68)
@export var value_color: Color = Color(0.961, 0.647, 0.141)

var report: RichTextLabel

var _opp: Node
var _mods: Node


func _ready() -> void:
	theme_type_variation = &"PromptPanel"
	mouse_filter = Control.MOUSE_FILTER_PASS
	report = RichTextLabel.new()
	report.name = "Report"
	report.bbcode_enabled = true
	report.fit_content = false
	report.scroll_active = true
	report.selection_enabled = true
	report.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(report)
	_opp = get_node_or_null(^"/root/Opposition")
	_mods = get_node_or_null(^"/root/Modifiers")
	if _opp:
		_opp.upgrade_changed.connect(func(_i, _o): refresh())
		_opp.alert_stage_changed.connect(func(_a, _b): refresh())
		_opp.opposition_reset.connect(refresh)
	if _mods:
		_mods.modifiers_changed.connect(refresh)
	visibility_changed.connect(func(): if is_visible_in_tree(): refresh())
	refresh()


## Rebuilds the report.
func refresh() -> void:
	if report:
		report.text = build_report()


## The report as BBCode text.
func build_report() -> String:
	var lines := PackedStringArray()
	lines.append("[b]%s[/b]" % heading_text)
	if _opp == null or _opp.get_state() == null:
		lines.append("No opposition data.")
		return "\n".join(lines)
	var st = _opp.get_state()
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
		lines.append("%s — %s" % [d.name, ", ".join(fx) if not fx.is_empty() else "no modifiers"])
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
		lines.append("%s: %s → %s%s" % [_stat_name(s), _num(base), _val(_num(_mods.get_value(s, base))), _unit(s)])
		for m in mods:
			lines.append("    " + INSPECTOR.describe_modifier(m))
	if not any:
		lines.append("No active modifiers.")
	return "\n".join(lines)


## Every statistic the opposition reads (stat registry read_by "Opposition"),
## in registry order.
func opposition_stats() -> PackedStringArray:
	var out := PackedStringArray()
	if _mods == null or _mods.registry == null:
		return out
	for id in _mods.registry.get_ids():
		if String(_mods.registry.get_stat(id).get("read_by", "")) == "Opposition":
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
	return "[color=#%s]%s[/color]" % [section_color.to_html(false), t]


func _val(t: String) -> String:
	return "[color=#%s]%s[/color]" % [value_color.to_html(false), t]


static func _num(v: float) -> String:
	var s := "%.3f" % v
	s = s.rstrip("0").rstrip(".")
	return "0" if s == "-0" else s


## The report as plain text (for tests).
func get_plain_text() -> String:
	return report.get_parsed_text()
