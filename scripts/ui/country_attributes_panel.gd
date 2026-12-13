extends VBoxContainer
## Shows the selected map country's fourteen attributes in the information panel.
##
## Display only: reads the country's CountryState from the WorldState autoload
## and never changes it. One row per attribute (name, value, and a 0–100 bar),
## in CountryState.ATTRIBUTES order; hovering a row shows what the attribute
## does. Hidden while no country is selected. Refreshes on selection, on every
## simulation tick, and immediately whenever WorldState reports a change to the
## shown country (so it updates even while the clock is paused).

const COUNTRY_STATE := preload("res://scripts/simulation/country_state.gd")

## Gameplay purpose of each attribute, shown as the row's tooltip.
const PURPOSES := {
	&"population_weight": "Contribution to global statistics",
	&"digitalization": "Potential for fictional AI influence",
	&"security": "Resistance to player influence",
	&"infrastructure_health": "Condition of simulated essential services: the weighted average of the country's 12 sectors (see Systems)",
	&"economic_health": "Available economic resilience",
	&"social_stability": "Ability to withstand fictional crises",
	&"government_capacity": "Strength of local opposition",
	&"research_capacity": "Contribution to counter-AI research",
	&"international_cooperation": "Ability to receive simulated assistance",
	&"recovery_capacity": "Speed of repairing damage",
	&"ai_influence": "Percentage of regional control",
	&"alert_level": "Local awareness of the player",
	&"adaptation": "Resistance to repeated player actions",
	&"offline_resilience": "Ability to remain functional without digital systems",
}

## The world map to follow (WorldMap node).
@export var map: Control
## How values are written (one decimal place by default).
@export var value_format: String = "%.1f"

var _world: Node
var _country_id := ""
## Colour of the Crisis Pressure line while the country is Collapsed.
@export var collapse_color: Color = Color(0.937, 0.325, 0.314)

var _values := {}   # attribute -> Label
## Crisis Pressure row (Phase 14): value + stage, bar, and the country's
## active crisis effects.
var crisis_value: Label
var crisis_bar: ProgressBar
var crisis_effects: Label
var crisis_row: Control
const CRISIS_TOOLTIP := "Crisis Pressure: how much fictional crisis stress the country is under (0–100). It moves gradually toward the pressure its sectors' condition points to; higher stages add penalties."
var _bars := {}     # attribute -> ProgressBar


func _ready() -> void:
	_world = get_node_or_null(^"/root/WorldState")
	_build_rows()
	visible = false
	if map == null or _world == null:
		push_warning("CountryAttributesPanel: missing map or WorldState")
		return
	map.region_selected.connect(_show)
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): _refresh())
	_world.country_changed.connect(func(id, _a, _v): if id == _country_id: _refresh())
	_world.world_reset.connect(_refresh)
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods:
		mods.modifiers_changed.connect(_refresh)
	_show(map.selected_region_id)


## The attribute value text currently shown for `attribute` (for tests/tools).
func get_shown_value(attribute: StringName) -> String:
	return _values[attribute].text if _values.has(attribute) else ""


func _build_crisis_row() -> void:
	var row := VBoxContainer.new()
	row.name = "CrisisPressure"
	crisis_row = row
	row.add_theme_constant_override(&"separation", 2)
	row.tooltip_text = CRISIS_TOOLTIP
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := Label.new()
	name_label.text = "CRISIS"
	name_label.add_theme_font_override(&"font", UiTokens.font("display"))
	name_label.add_theme_font_size_override(&"font_size", UiTokens.fs(13))
	name_label.add_theme_color_override(&"font_color", UiTokens.TEXT_DIM)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crisis_value = Label.new()
	crisis_value.name = "Value"
	crisis_value.theme_type_variation = &"AttributeValue"
	crisis_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	crisis_value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(name_label)
	line.add_child(crisis_value)
	crisis_bar = ProgressBar.new()
	crisis_bar.min_value = 0.0
	crisis_bar.max_value = 100.0
	crisis_bar.step = 0.0
	crisis_bar.show_percentage = false
	crisis_bar.custom_minimum_size.y = 14
	crisis_bar.add_theme_stylebox_override(&"background", StyleBoxEmpty.new())
	crisis_bar.add_theme_stylebox_override(&"fill", StyleBoxEmpty.new())
	crisis_bar.draw.connect(_draw_crisis_meter)
	crisis_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crisis_effects = Label.new()
	crisis_effects.name = "Effects"
	crisis_effects.theme_type_variation = &"AttributeName"
	crisis_effects.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	crisis_effects.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)
	row.add_child(crisis_bar)
	row.add_child(crisis_effects)
	add_child(row)


## The crisis line text, e.g. "42.0 — Unstable", "96.0 — COLLAPSED", and
## " · Recovering" while the country has the Recovering status.
func crisis_text(country_id: String) -> String:
	var c = _world.get_country(country_id)
	if c == null:
		return ""
	var nm: String = _world.get_crisis_stage_name(c.crisis_stage)
	var t := "%s — %s" % [value_format % c.crisis_pressure, nm.to_upper() if _world.is_collapse_stage(c.crisis_stage) else nm]
	if _world.is_recovering(country_id):
		t += " · Recovering"
	var si := get_node_or_null(^"/root/StatusInteractions")
	for sid in _world.get_country_statuses(country_id):
		var k: int = _world.get_status_stacks(country_id, sid)
		t += " · " + (si.get_status_name(sid) if si else sid) + (" ×%d" % k if k > 1 else "")
	return t


## The Crisis Pressure row's tooltip: what it is, then the current stage with
## its pressure range and description, e.g. "Current stage: Unstable (40–59):
## Recovery effectiveness reduced: …".
func crisis_tooltip(country_id: String) -> String:
	var c = _world.get_country(country_id)
	if c == null:
		return CRISIS_TOOLTIP
	var stages: Array = _world.get_crisis_stages()
	if c.crisis_stage >= stages.size():
		return CRISIS_TOOLTIP
	var st: Dictionary = stages[c.crisis_stage]
	var hi: String = "100" if c.crisis_stage + 1 >= stages.size() else str(int(stages[c.crisis_stage + 1].min_pressure) - 1)
	return "%s\n\nCurrent stage: %s (%d–%s): %s%s" % [CRISIS_TOOLTIP, st.name, int(st.min_pressure), hi, st.description, status_tooltip(country_id)]


## The statuses part of the crisis tooltip ("" if none; Steps 292–293): each
## status with its description, stacks and time left, then every matrix effect
## in numbers and what it does, e.g.
##   Volatile — unpredictable and easily disrupted
##     stacks 1 of 1, 31 h left
##     Damage ×1.25: Incoming damage in this country +25%
##     Upkeep ×1.20: All AI upkeep +20% world-wide, scaled by the share of countries with it (now +0.3%)
##     Influence ×0.65: not active yet (no game statistic for it)
##     No change: Influence, Research
## and finally the combined multiplier of all the country's statuses on each
## statistic, before and after the modifier manager's status limit.
func status_tooltip(country_id: String) -> String:
	var si := get_node_or_null(^"/root/StatusInteractions")
	var ids: PackedStringArray = _world.get_country_statuses(country_id)
	if si == null or ids.is_empty():
		return ""
	var mods := get_node_or_null(^"/root/Modifiers")
	var share := {}
	for m in _world.get_status_share_modifier_list():
		share[m.effect] = float(m.value)
	var lines := PackedStringArray(["", "", "Statuses (temporary conditions, separate from the crisis stage):"])
	for sid in ids:
		var stacks: int = _world.get_status_stacks(country_id, sid)
		lines.append("%s — %s" % [si.get_status_name(sid), si.get_status_description(sid).to_lower()])
		lines.append("    stacks %d of %d, %s left" % [stacks, si.get_max_stacks(sid), _world.describe_status_hours(country_id, sid)])
		var neutral := PackedStringArray()
		for eid in si.get_effect_ids():
			var v: float = si.get_multiplier(sid, eid)
			if is_equal_approx(v, 1.0):
				neutral.append(si.get_effect_name(eid))
				continue
			var mult := "×%.2f" % v
			if stacks > 1:
				mult += " per stack (×%s with %d)" % [_short(pow(v, stacks)), stacks]
			lines.append("    %s %s: %s" % [si.get_effect_name(eid), mult, _effect_meaning(si, mods, eid, v, share)])
		if not neutral.is_empty():
			lines.append("    No change: " + ", ".join(neutral))
	var combined := PackedStringArray()
	if mods and mods.has_method("get_group_combination"):
		for eid in si.get_effect_ids():
			var target: String = si.get_effect_target(eid)
			if target == "" or si.get_effect_scope(eid) != "country":
				continue
			var g: Dictionary = mods.get_group_combination("status", target, country_id)
			if g.is_empty():
				continue
			var t := "    %s ×%s" % [mods.get_label(target), _short(g.clamped)]
			if not is_equal_approx(g.raw, g.clamped):
				t += " (×%s before the limit)" % _short(g.raw)
			combined.append(t)
		if not combined.is_empty():
			var lim: Dictionary = mods.get_stacking_limit("status")
			lines.append("Combined here (all statuses%s):" % ("" if lim.is_empty() else ", limited to ×%s–×%s" % [_short(lim.min), _short(lim.max)]))
			lines.append_array(combined)
	return "\n".join(lines)


## What one effect multiplier does in play, e.g. "Incoming damage in this country +25%",
## "All AI upkeep +20% world-wide, scaled by the share of
## countries with it (now +0.3%)", "not active yet (no game statistic for it)".
func _effect_meaning(si: Node, mods: Node, eid: String, v: float, share: Dictionary) -> String:
	var target: String = si.get_effect_target(eid)
	if target == "":
		return "not active yet (no game statistic for it)"
	var pct := (v - 1.0) * 100.0
	var signed := ("+" if pct >= 0.0 else "−") + _short(absf(pct)) + "%"
	var label: String = mods.get_label(target) if mods else target
	if si.get_effect_scope(eid) == "global_share":
		var now: float = share.get(eid, 0.0)
		return "%s %s world-wide, scaled by the share of countries with it (now %s%s%%)" % [label, signed, "+" if now >= 0.0 else "−", _short(absf(now))]
	return "%s in this country %s" % [label, signed]


## Up to 3 decimals, trailing zeros dropped ("1.25", "0.5", "2").
static func _short(v: float) -> String:
	var s := "%.3f" % snappedf(v, 0.001)
	while s.ends_with("0"):
		s = s.left(-1)
	return s.trim_suffix(".")


## The country's active crisis effects, one per line ("" when Stable), e.g.
## "Country recovery −25%", "Event probability +50% (pending: …)".
func crisis_effects_text(country_id: String) -> String:
	var mods := get_node_or_null(^"/root/Modifiers")
	var lines := PackedStringArray()
	for m in _world.get_country_crisis_modifiers(country_id):
		var v := float(m.value)
		var txt: String = ("+" if v >= 0 else "−") + str(absf(v)).trim_suffix(".0") + ("%" if String(m.operation) == "percent" else "")
		var label: String = mods.get_label(String(m.target)) if mods else String(m.target)
		var pend: String = ""
		if mods and not mods.is_active(String(m.target)):
			pend = " (pending: %s)" % mods.registry.get_pending_system(String(m.target))
		lines.append("%s %s%s" % [label, txt, pend])
	var c = _world.get_country(country_id)
	var loss: float = _world.get_sustained_crisis_loss(country_id)
	if loss > 0.0:
		lines.append("Stability −%s an hour (sustained crisis, %d h)" % [str(snappedf(loss, 0.01)), c.crisis_hours])
	elif c and c.crisis_hours > 0:
		lines.append("Sustained crisis: %d of %d h before stability starts to fall" % [c.crisis_hours, int(_world.load_crisis_config().stability_loss_sustain_hours)])
	var regain: float = _world.get_stability_recovery(country_id)
	if regain > 0.0:
		lines.append("Stability recovering +%s an hour (toward %s)" % [str(snappedf(regain, 0.01)), value_format % c.stability_baseline])
	if _world.is_recovering(country_id):
		var cfg_r: Resource = _world.load_crisis_config()
		lines.append("RECOVERING until Crisis Pressure is below %s (new damage interrupts it):" % str(snappedf(cfg_r.recovery_end_pressure, 0.1)).trim_suffix(".0"))
		for m in _world.get_recovery_modifier_list(cfg_r):
			lines.append("    " + ("Sector recovery" if m.target == &"country_recovery" else "Crisis Pressure falls") + " +%s%%%s" % [str(snappedf(m.value, 0.1)).trim_suffix(".0"), "" if m.target == &"country_recovery" else " faster"])
	lines.append_array(event_effects_lines(country_id))
	lines.append_array(status_effects_lines(country_id))
	if _world.is_permanently_collapsed(country_id):
		lines.append("PERMANENTLY COLLAPSED (cannot recover)")
	elif _world.is_collapsed(country_id):
		var cfg_p: Resource = _world.load_crisis_config()
		lines.append("Collapsed (temporary): permanent after %d h in collapse — %d of %d h, %d h left" % [maxi(1, cfg_p.permanent_collapse_hours), _world.get_collapse_hours(country_id), maxi(1, cfg_p.permanent_collapse_hours), _world.get_hours_to_permanent_collapse(country_id)])
		if not _world.is_recovering(country_id):
			lines.append("Recovery begins after %d h without new damage — %d of %d h" % [maxi(1, cfg_p.recovery_quiet_hours), mini(_world.get_quiet_hours(country_id), maxi(1, cfg_p.recovery_quiet_hours)), maxi(1, cfg_p.recovery_quiet_hours)])
	return "\n".join(lines)


## The random events acting on this country (Steps 312–314), one line per
## modifier, e.g. "EVENT: Digital Exodus — Influence generation −30% (60 h left)".
func event_effects_lines(country_id: String) -> PackedStringArray:
	var lines := PackedStringArray()
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods == null:
		return lines
	for s in mods.get_inspection():
		for m in s.modifiers:
			if m.country != country_id or not String(m.source).begins_with("event:"):
				continue
			var v := float(m.value)
			var amount: String = ("×" + _short(v)) if m.kind == "multiplier" else (("+" if v >= 0.0 else "−") + _short(absf(v)) + ("%" if m.kind == "percent" else ""))
			lines.append("EVENT: %s — %s %s%s" % [String(m.source).split(":")[1], s.name, amount, "" if int(m.hours_left) <= 0 else " (%d h left)" % int(m.hours_left)])
	return lines


## The country's gameplay statuses (Step 286) with their matrix effects, e.g.
## "VOLATILE (unpredictable and easily disrupted) — 31 h left:", "    Damage ×1.25
## (incoming harm to its sectors)", "    Upkeep ×1.20 (world-wide, by share of
## countries: now +5%)". Neutral (×1) effects are left out.
func status_effects_lines(country_id: String) -> PackedStringArray:
	var lines := PackedStringArray()
	var si := get_node_or_null(^"/root/StatusInteractions")
	if si == null:
		return lines
	var share := {}
	for m in _world.get_status_share_modifier_list():
		share[m.effect] = float(m.value)
	for sid in _world.get_country_statuses(country_id):
		var stacks: int = _world.get_status_stacks(country_id, sid)
		var cap: int = si.get_max_stacks(sid)
		if cap <= 1:
			lines.append("%s (%s) — %d h left:" % [si.get_status_name(sid).to_upper(), si.get_status_description(sid).to_lower(), _world.get_status_hours_left(country_id, sid)])
		else:
			lines.append("%s ×%d (%s) — stacks %d of %d, %s left:" % [si.get_status_name(sid).to_upper(), stacks, si.get_status_description(sid).to_lower(), stacks, cap, _world.describe_status_hours(country_id, sid)])
		for e in _world.describe_status(sid):
			if is_equal_approx(e.value, 1.0):
				continue
			var mult := "×%.2f" % e.value
			var where := ""
			if e.target == "":
				where = " (pending: not connected yet)"
			elif e.scope == "global_share":
				var v: float = share.get(e.effect, 0.0)
				where = " (world-wide, by share of countries: now %s%s%%)" % ["+" if v >= 0.0 else "−", str(snappedf(absf(v), 0.1)).trim_suffix(".0")]
			else:
				where = " (this country)"
			lines.append("    %s %s%s" % [e.name, mult, where])
	return lines


func _build_rows() -> void:
	_build_crisis_row()
	# visual-first pass: a radar of the key stats, then one row per attribute
	# drawn as icon + segmented gauge + number (the name lives in the tooltip)
	# the radar sits above the list (outside it, so the list stays rows only)
	_radar = preload("res://scripts/ui/components/attribute_radar.gd").new()
	_radar.name = "AttributeRadar"
	_place_radar.call_deferred()
	add_theme_constant_override(&"separation", 7)
	for a in COUNTRY_STATE.ATTRIBUTES:
		var row := HBoxContainer.new()
		row.name = String(a)
		row.add_theme_constant_override(&"separation", 10)
		row.custom_minimum_size.y = 26
		row.tooltip_text = "%s\n%s" % [COUNTRY_STATE.LABELS[a], PURPOSES.get(a, "")]
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		# the name label keeps its text (tooltips, tools) but shows a glyph
		var name_label := Label.new()
		name_label.name = "Name"
		name_label.text = COUNTRY_STATE.LABELS[a]
		name_label.clip_text = true
		name_label.custom_minimum_size = Vector2(26, 26)
		name_label.add_theme_color_override(&"font_color", Color(0, 0, 0, 0))
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := Control.new()
		icon.name = "Icon"
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.draw.connect(_draw_icon.bind(icon, a))
		name_label.add_child(icon)
		var bar := ProgressBar.new()
		bar.name = "Bar"
		bar.min_value = COUNTRY_STATE.MIN_VALUE
		bar.max_value = COUNTRY_STATE.MAX_VALUE
		bar.step = 0.0
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 12)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_theme_stylebox_override(&"background", StyleBoxEmpty.new())
		bar.add_theme_stylebox_override(&"fill", StyleBoxEmpty.new())
		bar.draw.connect(_draw_gauge.bind(bar, a))
		var value_label := Label.new()
		value_label.name = "Value"
		value_label.theme_type_variation = &"AttributeValue"
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value_label.custom_minimum_size.x = 44
		value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(name_label)
		row.add_child(bar)
		row.add_child(value_label)
		add_child(row)
		_values[a] = value_label
		_bars[a] = bar


var _radar: Control
## The attributes the radar shows (the country's profile at a glance).
const RADAR := [&"digitalization", &"security", &"economic_health", &"social_stability",
	&"government_capacity", &"research_capacity", &"recovery_capacity", &"offline_resilience"]


# The colour a gauge uses: AI influence violet, alert level amber to red,
# everything else the scheme accent.
static func gauge_color(a: StringName, v: float) -> Color:
	match a:
		&"ai_influence": return UiTokens.VIOLET
		&"alert_level": return UiTokens.AMBER.lerp(UiTokens.RED, clampf(v / 100.0, 0.0, 1.0))
	return UiTokens.CYAN


func _draw_icon(icon: Control, a: StringName) -> void:
	var col := gauge_color(a, _bars[a].value if _bars.has(a) else 50.0)
	preload("res://scripts/ui/design/ui_glyphs.gd").draw(icon, String(a), icon.size / 2.0, 10.0, col, 1.6)


# Twenty segments, lit up to the value, brightest at the leading edge.
func _draw_gauge(bar: ProgressBar, a: StringName) -> void:
	var n := 20
	var gap := 2.0
	var w := (bar.size.x - gap * (n - 1)) / n
	var v := bar.value / maxf(1.0, bar.max_value)
	var lit := int(round(v * n))
	var col := gauge_color(a, bar.value)
	for i in n:
		var r := Rect2(Vector2(i * (w + gap), 0), Vector2(w, bar.size.y))
		if i < lit:
			var k := 0.55 + 0.45 * float(i + 1) / maxf(1.0, lit)
			bar.draw_rect(r, Color(col.r, col.g, col.b, k))
			bar.draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), col.lightened(0.45))
		else:
			bar.draw_rect(r, Color(UiTokens.LINE.r, UiTokens.LINE.g, UiTokens.LINE.b, 0.55))


func _show(country_id: String) -> void:
	_country_id = country_id
	visible = country_id != "" and _world.has_country(country_id)
	_refresh()


func _refresh() -> void:
	if not visible:
		return
	var state = _world.get_country(_country_id)
	if state == null:
		visible = false
		return
	crisis_value.text = crisis_text(_country_id)
	if _world.is_collapsed(_country_id) or _world.is_permanently_collapsed(_country_id):
		crisis_value.add_theme_color_override(&"font_color", collapse_color)
	else:
		crisis_value.remove_theme_color_override(&"font_color")
	if crisis_bar.value != state.crisis_pressure:
		crisis_bar.value = state.crisis_pressure
		crisis_bar.queue_redraw()
	crisis_effects.text = crisis_effects_text(_country_id)
	var tip := crisis_tooltip(_country_id)
	if crisis_row.tooltip_text != tip:
		crisis_row.tooltip_text = tip
	crisis_effects.visible = crisis_effects.text != ""
	for a in COUNTRY_STATE.ATTRIBUTES:
		var v: float = _world.get_effective_attribute(_country_id, a)   # with modifiers (e.g. offline resilience +15)
		_values[a].text = value_format % v
		if _bars[a].value != v:
			_bars[a].value = v
			_bars[a].queue_redraw()
			_bars[a].get_parent().get_node(^"Name/Icon").queue_redraw()
	if _radar:
		var vals := {}
		for a in RADAR:
			vals[a] = _world.get_effective_attribute(_country_id, a)
		_radar.set_values(vals)


# Crisis pressure as a segmented meter banded by stage colour (calm teal,
# amber, red, dark red), with the bands' boundaries marked.
func _draw_crisis_meter() -> void:
	var b := crisis_bar
	var n := 25
	var gap := 2.0
	var w := (b.size.x - gap * (n - 1)) / n
	var lit := int(round(b.value / 100.0 * n))
	for i in n:
		var t := float(i + 0.5) / n
		var col := UiTokens.TEAL
		if t > 0.8:
			col = Color(0.62, 0.12, 0.18)
		elif t > 0.6:
			col = UiTokens.RED
		elif t > 0.4:
			col = UiTokens.AMBER
		elif t > 0.2:
			col = UiTokens.TEAL.lerp(UiTokens.AMBER, 0.45)
		var r := Rect2(Vector2(i * (w + gap), 0), Vector2(w, b.size.y))
		if i < lit:
			b.draw_rect(r, col)
			b.draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), col.lightened(0.4))
		else:
			b.draw_rect(r, Color(col.r, col.g, col.b, 0.14))


func _place_radar() -> void:
	var host := get_parent() as Control
	if host == null or _radar.get_parent():
		return
	host.add_child(_radar)
	_radar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_radar.offset_left = offset_left
	_radar.offset_right = offset_right
	_radar.offset_top = offset_top
	_radar.offset_bottom = offset_top + 228.0
	offset_top += 236.0
	_radar.visible = visible
	visibility_changed.connect(func(): _radar.visible = visible)
