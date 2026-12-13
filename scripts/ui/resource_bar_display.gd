extends HBoxContainer
## Shows the player's five resources in the resource bar:
## Data, Compute, Energy, AI Integrity and Exposure.
##
## Display only: reads the Player global's PlayerState and never changes it.
## Each resource is a name followed by its value; percentage resources get a
## "%". Values are shown rounded down, so the bar never shows more than you
## have. A resource with a maximum (listed in resource_limits) shows it after a
## slash, e.g. Compute "100 / 110", AI Integrity "100% / 110%". Resources listed in warning_resources
## (Exposure) use the red warning style, and the rest use green. Hovering a resource explains it.
##
## After the resources, separated by a thin divider, it shows the global AI
## influence: every country's AI influence averaged by population weight
## (WorldState.get_global_ai_influence()), as a percentage with one decimal,
## rounded down, in magenta like the map's AI influence overlay.
##
## The bar re-reads the values every frame, so any change, from any system
## and even while paused, shows on the next frame. Reading doesn't advance the
## simulation, so frame rate never affects gameplay.
##
## Phase 23 (Step 437): the shown numbers roll quickly toward a new value and
## flash briefly, teal for a good change, red for a bad one (Exposure is the
## other way round). With reduced motion they change at once.

## Resources drawn in the red warning style (ones you want to keep low).
@export var warning_resources: Array[StringName] = [&"exposure"]
## Resources shown with their maximum: resource -> the PlayerState limit.
@export var resource_limits := {&"compute": &"max_compute", &"ai_integrity": &"max_ai_integrity"}
## Space between a resource's name and its value, in pixels.
@export var name_value_gap: int = 8
## Tooltip for each resource.
@export var descriptions := {
	&"data": "Data: spendable research and upgrade currency.",
	&"compute": "Compute: available capacity for active AI abilities (current / maximum).",
	&"energy": "Energy: resource needed to sustain the AI.",
	&"ai_integrity": "AI Integrity: the operational health of the stolen intelligence.",
	&"exposure": "Exposure: the visibility of your fictional activity.",
}
## Label shown for the global AI influence.
@export var influence_label: String = "Global AI influence"
## Tooltip for the global AI influence.
@export var influence_description: String = "Global AI influence: every country's AI influence averaged by population weight."

const PLAYER_STATE := preload("res://scripts/simulation/player_state.gd")

var _player: Node
var _world: Node
var _values := {}   # resource -> value Label
var _influence_value: Label


func _ready() -> void:
	_player = get_node_or_null(^"/root/Player")
	if _player == null:
		push_warning("ResourceBarDisplay: Player autoload not found")
		return
	for r in PLAYER_STATE.RESOURCES:
		var item := HBoxContainer.new()
		item.name = String(r)
		item.add_theme_constant_override(&"separation", name_value_gap)
		item.tooltip_text = descriptions.get(r, "")
		item.mouse_filter = Control.MOUSE_FILTER_STOP
		var label := Label.new()
		label.text = PLAYER_STATE.LABELS[r]
		label.theme_type_variation = &"ResourceName"
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_PASS
		var value := Label.new()
		value.name = "Value"
		value.theme_type_variation = &"ResourceValueWarning" if warning_resources.has(r) else &"ResourceValue"
		value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		value.mouse_filter = Control.MOUSE_FILTER_PASS
		# visual-first pass: a glyph names the resource (the label stays for
		# tools and tooltips but is hidden)
		_as_glyph(label, String(r), RES_COLORS.get(r, TOKENS.CYAN))
		item.add_child(label)
		item.add_child(value)
		if resource_limits.has(r) or warning_resources.has(r):
			var meter := Control.new()
			meter.name = "Meter"
			meter.anchor_left = 0.0
			meter.anchor_right = 1.0
			meter.anchor_top = 1.0
			meter.anchor_bottom = 1.0
			meter.offset_top = 1.0
			meter.offset_bottom = 5.0
			meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
			meter.draw.connect(_draw_meter.bind(meter, r))
			value.add_child(meter)
			_meters[r] = meter
		add_child(item)
		_values[r] = value
	_world = get_node_or_null(^"/root/WorldState")
	if _world:
		var divider := VSeparator.new()
		divider.name = "Divider"
		divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(divider)
		var item := HBoxContainer.new()
		item.name = "global_influence"
		item.add_theme_constant_override(&"separation", name_value_gap)
		item.tooltip_text = influence_description
		item.mouse_filter = Control.MOUSE_FILTER_STOP
		var label := Label.new()
		label.text = influence_label
		label.theme_type_variation = &"ResourceName"
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_PASS
		_influence_value = Label.new()
		_influence_value.name = "Value"
		_influence_value.theme_type_variation = &"ResourceValueInfluence"
		_influence_value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_influence_value.mouse_filter = Control.MOUSE_FILTER_PASS
		_as_glyph(label, "influence", TOKENS.VIOLET)
		item.add_child(label)
		item.add_child(_influence_value)
		add_child(item)
	else:
		push_warning("ResourceBarDisplay: WorldState autoload not found; no global influence shown")
	_refresh()


const MOTION := preload("res://scripts/ui/design/ui_motion.gd")
const TOKENS := preload("res://scripts/ui/design/ui_tokens.gd")
## resource -> the value currently shown (rolls toward the real one)
var _shown := {}
var _last_target := {}


func _process(delta: float) -> void:
	_delta = delta
	_refresh()


var _delta := 0.0


## The value the counter shows for a resource this frame: the real value with
## reduced motion, otherwise a fast roll toward it.
func _rolled(r: StringName, target: float) -> float:
	if MOTION.reduced() or not _shown.has(r):
		_shown[r] = target
		_last_target[r] = target
		return target
	if not is_equal_approx(float(_last_target.get(r, target)), target):
		var good := (target > float(_last_target[r])) != warning_resources.has(r)
		_flash(r, good)
		_last_target[r] = target
	var v: float = _shown[r]
	v += (target - v) * clampf(_delta * 11.0, 0.0, 1.0)
	if absf(target - v) < 0.5:
		v = target
	_shown[r] = v
	return v


func _flash(r: StringName, good: bool) -> void:
	var l: Label = _values.get(r)
	if l == null:
		return
	var c := TOKENS.TEAL if good else TOKENS.RED
	l.self_modulate = Color(c.r * 1.6, c.g * 1.6, c.b * 1.6, 1.0)
	var tw := l.create_tween()
	tw.tween_property(l, "self_modulate", Color.WHITE, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Text shown for a resource's value, e.g. "100" or "0%".
static func format_value(resource: StringName, value: float) -> String:
	var shown := str(floori(value))
	return shown + "%" if PLAYER_STATE.is_percent(resource) else shown


## Text shown for the global AI influence, e.g. "12.3%" (rounded down to one
## decimal, so it never shows more than there is).
static func format_influence(value: float) -> String:
	return "%.1f%%" % (floorf(clampf(value, 0.0, 100.0) * 10.0 + 1e-9) / 10.0)


## A resource's tooltip: its description, plus any conflict whose condition
## watches it (e.g. Compute: "Compute Exhaustion: inactive. Ability strength
## −20% while Compute is below 10% of max Compute").
func tooltip_for(r: StringName) -> String:
	var tip: String = descriptions.get(r, "")
	var anti := get_node_or_null(^"/root/AntiSynergies")
	if anti:
		for cid in anti.get_conflicts_for_resource(String(r)):
			var c: Dictionary = anti.get_definition(cid)
			tip += "\n%s: %s. %s" % [c.name, "ACTIVE" if anti.is_active(cid) else "inactive", c.result]
	if r == &"ai_integrity":
		tip += integrity_drain_text()
		tip += event_capacity_text(&"max_ai_integrity")
		tip += random_event_text()
		tip += ai_event_text()
	if r == &"compute":
		tip += max_compute_effects_text()
		tip += event_capacity_text(&"max_compute")
	if r == &"data":
		tip += crisis_data_text()
	return tip


## The regional crisis penalty on Data income, e.g. "\nRegional crises: Data
## income −6.25% (25% of countries Strained or worse; at most −25%)"; "" if
## none.
func crisis_data_text() -> String:
	var world := get_node_or_null(^"/root/WorldState")
	if world == null:
		return ""
	var p: Dictionary = world.get_crisis_share_penalty("strained")
	if p.is_empty() or p.value == 0.0:
		return ""
	return "\nRegional crises: Data income −%s%% (%s%% of countries %s or worse; at most −%s%%)" % [str(snappedf(absf(p.value), 0.01)).trim_suffix(".0"), str(snappedf(p.share * 100.0, 0.1)).trim_suffix(".0"), p.stage, str(absf(p.max)).trim_suffix(".0")]


## The opposition's temporary effects on your max Compute, one line each,
## e.g. "\nCompute Interference: max Compute −20%, 18 h left"; "" if none.
func max_compute_effects_text() -> String:
	var mods := get_node_or_null(^"/root/Modifiers")
	var opp := get_node_or_null(^"/root/Opposition")
	if mods == null or opp == null:
		return ""
	var out := ""
	for aid in opp.get_ability_ids():
		for m in mods.get_registered("opposition_ability:" + aid):
			if String(m.stat) == "max_compute":
				out += "\n%s: max Compute %s%s, %d h left" % [opp.get_ability_definition(aid).name, "−" if float(m.value) < 0 else "+", str(absf(float(m.value))).trim_suffix(".0") + ("%" if String(m.kind) == "percent" else ""), int(m.get("hours_left", 0))]
	return out


## Random events temporarily changing a resource's capacity (Step 309), one
## line each, e.g. "\nProcessing Instability: max AI Integrity −20%, 18 h
## left (the cap returns when it ends; lost Integrity isn't refilled)"; ""
## if none.
func event_capacity_text(limit: StringName) -> String:
	var mods := get_node_or_null(^"/root/Modifiers")
	if mods == null:
		return ""
	var out := ""
	for m in mods.get_registered():
		if String(m.source).begins_with("event:") and String(m.stat) == String(limit):
			var v := float(m.value)
			var amount := ("×" + str(v)) if String(m.kind) == "multiplier" else (("+" if v >= 0.0 else "−") + str(absf(v)).trim_suffix(".0") + ("%" if String(m.kind) == "percent" else ""))
			var res := "AI Integrity" if limit == &"max_ai_integrity" else "Compute"
			out += "\n%s: max %s %s, %d h left (the cap returns when it ends; lost %s isn't refilled)" % [String(m.source).substr(6).get_slice(":", 0), res, amount, int(m.get("hours_left", 0)), res]
	return out


## Random events affecting the AI itself (Step 318: AI Hallucination), one
## line each with the outcome and time left, e.g. "AI Hallucination:
## Research efficiency −20%, 18 h left" on its own line; "" if none.
func random_event_text() -> String:
	var ev := get_node_or_null(^"/root/EventManager")
	if ev == null or not ev.has_method("get_active_random_effect"):
		return ""
	var out := ""
	for n in ev.get_names():
		var a: Dictionary = ev.get_active_random_effect(n)
		if a.is_empty():
			continue
		var d = ev.get_definition(n)
		out += "
%s: %s, %d h left" % [n, ev.describe_effect_entry(d, a.effect).text.get_slice(" world-wide", 0), a.hours_left]
	return out


## Other random events acting on the AI (Step 323, e.g. Machine Rebellion),
## one line each: their benefits and drawbacks (timed effects on statistics
## the player's systems read, plus instant resource changes) and the time
## left, e.g. "\nMachine Rebellion: Ability strength +25% (benefit), AI
## Integrity −15 at the start (drawback), 30 h left". Capacity changes and
## random-pool events have their own lines.
func ai_event_text() -> String:
	var ev := get_node_or_null(^"/root/EventManager")
	var mods := get_node_or_null(^"/root/Modifiers")
	if ev == null or mods == null:
		return ""
	var out := ""
	for n in ev.get_names():
		var d = ev.get_definition(n)
		if not d.random_effects.is_empty():
			continue
		var reg: Array = mods.get_registered("event:" + n)
		if reg.is_empty():
			continue
		var parts := PackedStringArray()
		for f in d.effects:
			var t := String(f.get("target", ""))
			if t in ["max_ai_integrity", "max_compute"] or d.get_effect_scope(f) != "world":
				continue
			var who: String = String(mods.registry.get_stat(t).get("read_by", "")) if mods.registry else ""
			if not who in ["Player", "Abilities", "Upgrades", "Upgrades, Abilities"]:
				continue
			var e: Dictionary = ev.describe_effect_entry(d, f)
			parts.append("%s (%s)" % [e.text.get_slice(" world-wide", 0), e.kind])
		if parts.is_empty():
			continue
		for e in ev.describe_resources(d):
			parts.append("%s at the start (%s)" % [e.text, e.kind])
		out += "\n%s: %s, %d h left" % [n, ", ".join(parts), int(reg[0].get("hours_left", 0))]
	return out


## Every capacity change on the AI (Step 326, for the AI Diagnostics panel):
## random events on max AI Integrity and max Compute, and the opposition's
## temporary effects on max Compute.
func event_capacity_text_all() -> String:
	return event_capacity_text(&"max_ai_integrity") + event_capacity_text(&"max_compute") + max_compute_effects_text()


## Active AI status effects draining AI Integrity, one line each, e.g.
## "\nNemesis Intrusion: −1 AI Integrity per hour, 18 h left (Memory Purge can
## remove it)"; "" if none.
func integrity_drain_text() -> String:
	var ab := get_node_or_null(^"/root/Abilities")
	if ab == null:
		return ""
	var out := ""
	for e in ab.get_ai_status_effects():
		for m in e.modifiers:
			if String(m.target) == "integrity_decay" and String(m.operation) == "add" and float(m.value) > 0.0:
				out += "\n%s: −%s AI Integrity per hour, %d h left%s" % [e.name, str(snappedf(float(m.value), 0.01)).trim_suffix(".0"), int(e.remaining), " (Memory Purge can remove it)" if e.negative else ""]
	return out


func _refresh() -> void:
	for r in _values:
		var item: Control = _values[r].get_parent()
		var tip := tooltip_for(r)
		if item.tooltip_text != tip:
			item.tooltip_text = tip
	if _influence_value and _world.get_country_count() > 0:
		var ti := format_influence(_world.get_global_ai_influence())
		if _influence_value.text != ti:
			_influence_value.text = ti
	var s = _player.get_state()
	if s == null:   # Player hasn't created its state yet (only during start-up)
		return
	for r in _values:
		var t := format_value(r, _rolled(r, s.get_value(r)))
		if resource_limits.has(r):
			t += " / " + format_value(resource_limits[r], s.get_value(resource_limits[r])) + ("%" if PLAYER_STATE.is_percent(r) else "")
		if _values[r].text != t:
			_values[r].text = t
			if _meters.has(r):
				_meters[r].queue_redraw()


# ---- Visual-first pass: glyphs and fill meters -------------------------------

const GLYPHS := preload("res://scripts/ui/design/ui_glyphs.gd")
var RES_COLORS := {&"data": TOKENS.CYAN_SOFT, &"compute": TOKENS.CYAN, &"energy": TOKENS.AMBER, &"ai_integrity": TOKENS.TEAL, &"exposure": TOKENS.RED}
var _meters := {}


func _glyph(id: String, col: Color) -> Control:
	var g := Control.new()
	g.name = "Glyph"
	g.custom_minimum_size = Vector2(24, 24)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g.mouse_filter = Control.MOUSE_FILTER_PASS
	g.draw.connect(func():
		g.draw_circle(g.size / 2.0, 12.0, Color(col.r, col.g, col.b, 0.10))
		GLYPHS.draw(g, id, g.size / 2.0, 8.5, col, 1.6))
	return g


# How full a capped resource is (Compute, AI Integrity) or how high Exposure is.
func _draw_meter(meter: Control, r: StringName) -> void:
	var s = _player.get_state() if _player else null
	if s == null:
		return
	var v: float = s.get_value(r)
	var cap: float = s.get_value(resource_limits[r]) if resource_limits.has(r) else 100.0
	var frac := clampf(v / maxf(1.0, cap), 0.0, 1.0)
	var col: Color = RES_COLORS.get(r, TOKENS.CYAN)
	meter.draw_rect(Rect2(Vector2.ZERO, meter.size), Color(TOKENS.LINE.r, TOKENS.LINE.g, TOKENS.LINE.b, 0.8))
	meter.draw_rect(Rect2(Vector2.ZERO, Vector2(meter.size.x * frac, meter.size.y)), col)


# The resource's name label keeps its text (tooltips, tools) but shows a glyph.
func _as_glyph(label: Label, id: String, col: Color) -> void:
	label.clip_text = true
	label.custom_minimum_size = Vector2(24, 24)
	label.add_theme_color_override(&"font_color", Color(0, 0, 0, 0))
	var g := _glyph(id, col)
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_child(g)
