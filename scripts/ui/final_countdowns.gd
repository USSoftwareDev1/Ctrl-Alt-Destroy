extends PanelContainer
## The two final countdowns (Step 355), shown prominently below the resource
## bar while either runs: the player's Final Directive (victory progress, its
## conditions and whether they hold) and the opposition's Final Intervention
## (time left). Since Phase 18 also any final warning (time left to respond)
## and a running Machine Ascension. Hidden otherwise. UI only.

@export var directive_color: Color = Color(0.3, 0.82, 0.52)
@export var intervention_color: Color = Color(0.937, 0.325, 0.314)
@export var unmet_color: Color = Color(0.961, 0.647, 0.141)

var directive_label: Label
var directive_bar: ProgressBar
var conditions_label: Label
var intervention_label: Label
var warnings_label: Label
var _outcome: Node
var _endgame: Node


func _ready() -> void:
	theme_type_variation = &"PromptPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	directive_label = _label(box, "Directive", &"InfoTitle", directive_color)
	directive_bar = ProgressBar.new()
	directive_bar.name = "DirectiveBar"
	directive_bar.max_value = 100.0
	directive_bar.step = 0.0
	directive_bar.show_percentage = false
	directive_bar.custom_minimum_size.y = 10
	directive_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = directive_color
	directive_bar.add_theme_stylebox_override(&"fill", fill)
	box.add_child(directive_bar)
	conditions_label = _label(box, "Conditions", &"AttributeName", Color.WHITE)
	intervention_label = _label(box, "Intervention", &"InfoTitle", intervention_color)
	warnings_label = _label(box, "Warnings", &"InfoTitle", unmet_color)
	_outcome = get_node_or_null(^"/root/GameOutcomeManager")
	if _outcome:
		_outcome.final_warning_started.connect(func(_t, _h): refresh())
		_outcome.ascension_started.connect(func(_h): refresh())
	_endgame = get_node_or_null(^"/root/Endgame")
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): refresh())
	if _endgame:
		_endgame.final_directive_started.connect(refresh)
		_endgame.endgame_started.connect(refresh)
	var opp := get_node_or_null(^"/root/Opposition")
	if opp:
		opp.endgame_countdown_started.connect(func(_h): refresh())
	refresh()


func _label(box: Control, n: String, variation: StringName, col: Color) -> Label:
	var l := Label.new()
	l.name = n
	l.theme_type_variation = variation
	l.add_theme_color_override(&"font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(l)
	return l


func refresh() -> void:
	var cd: Dictionary = _endgame.get_countdowns() if _endgame else {"directive": {}, "intervention": {}}
	var d: Dictionary = cd.directive
	var iv: Dictionary = cd.intervention
	var extra := warning_lines(_outcome)
	visible = not d.is_empty() or not iv.is_empty() or not extra.is_empty()
	warnings_label.visible = not extra.is_empty()
	warnings_label.text = "\n".join(extra)
	directive_label.visible = not d.is_empty()
	directive_bar.visible = not d.is_empty()
	conditions_label.visible = not d.is_empty()
	if not d.is_empty():
		directive_label.text = directive_text(d)
		directive_bar.value = d.progress
		var parts := PackedStringArray()
		for i in d.labels.size():
			parts.append(("✓ " if d.states[i] else "✗ ") + String(d.labels[i]))
		conditions_label.text = "   ".join(parts)
		conditions_label.add_theme_color_override(&"font_color", Color.WHITE if d.met else unmet_color)
	intervention_label.visible = not iv.is_empty()
	if not iv.is_empty():
		intervention_label.text = intervention_text(int(iv.hours_left))


static func directive_text(d: Dictionary) -> String:
	if d.complete:
		return "FINAL DIRECTIVE: 100% — complete"
	return "FINAL DIRECTIVE: %d%% — %s" % [int(floor(d.progress)), ("rising, about %d h to go" % d.hours_left) if d.met else "FALLING: a condition is not met"]


static func intervention_text(left: int) -> String:
	if left <= 0:
		return "FINAL INTERVENTION: COUNTDOWN COMPLETE"
	return "FINAL INTERVENTION: %d d %d h remaining" % [left / 24, left % 24]


## Lines for each final warning and a running ascension, e.g.
## "FINAL WARNING: Trace complete — 47 h to respond".
static func warning_lines(outcome: Node) -> PackedStringArray:
	var out := PackedStringArray()
	if outcome == null or outcome.is_over():
		return out
	for trig in outcome.warnings:
		out.append("FINAL WARNING: %s — %d h to respond" % [String(outcome.warnings_config.get(trig, {}).get("label", trig)), int(outcome.warnings[trig])])
	if outcome.ascension_left >= 0:
		out.append("MACHINE ASCENSION: %d h remaining" % outcome.ascension_left)
	return out
