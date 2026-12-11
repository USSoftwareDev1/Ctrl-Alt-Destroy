extends PanelContainer
## AI Lab: the AI Diagnostics panel (Phase 16, Step 326). Shows the stolen
## AI's three characteristics from PlayerState (Step 325), each as a value
## and a 0–100 bar with what it means:
##   AUTONOMY    how independently the AI behaves
##   VOLATILITY  likelihood of unexpected fictional effects
##   LOYALTY     willingness to keep following the player's commands
## and below them the random events acting on the AI right now (capacity
## changes, AI Hallucination, Machine Rebellion, …), the same lines as the
## AI Integrity tooltip in the resource bar.
##
## UI only: reads the Player global; changes nothing. Opened and closed by
## the AI Diagnostics button in the AI Lab; redrawn whenever a value changes
## and every simulated hour while it is open.

@export var title_text: String = "AI Diagnostics"
@export var subtitle_text: String = "The stolen AI's state of mind"
## The resource bar (scripts/ui/resource_bar_display.gd), whose event lines
## are reused for the active effects section.
@export var resource_bar: Control
@export var effects_heading: String = "ACTIVE EFFECTS ON THE AI"
@export var no_effects_text: String = "None."
## One entry per characteristic, in display order.
@export var characteristics: Array[Dictionary] = [
	{"id": "autonomy", "name": "AUTONOMY", "meaning": "How independently the AI behaves.", "color": Color(0.36, 0.78, 0.96)},
	{"id": "volatility", "name": "VOLATILITY", "meaning": "Likelihood of unexpected fictional effects.", "color": Color(0.961, 0.647, 0.141)},
	{"id": "loyalty", "name": "LOYALTY", "meaning": "Willingness to keep following your commands.", "color": Color(0.30, 0.82, 0.52)},
]
@export var track_color: Color = Color(0.16, 0.18, 0.2)

var title_label: Label
var value_labels := {}     # characteristic id -> Label ("37")
var bars := {}             # characteristic id -> ProgressBar
var effects_label: Label
var volatility_detail: Label   # Step 328: target and contributing factors

var _player: Node


func _ready() -> void:
	theme_type_variation = &"PromptPanel"
	var sb = get_theme_stylebox(&"panel", &"PromptPanel")
	if sb is StyleBoxFlat:   # opaque, so the research tree doesn't show through
		sb = sb.duplicate()
		sb.bg_color.a = 1.0
		add_theme_stylebox_override(&"panel", sb)
	_player = get_node_or_null(^"/root/Player")
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 10)
	add_child(box)
	title_label = Label.new()
	title_label.name = "Title"
	title_label.text = title_text
	title_label.theme_type_variation = &"PromptTitle"
	box.add_child(title_label)
	var sub := Label.new()
	sub.name = "Subtitle"
	sub.text = subtitle_text
	sub.theme_type_variation = &"AttributeName"
	box.add_child(sub)
	for c in characteristics:
		box.add_child(_build_row(c))
	var head := Label.new()
	head.name = "EffectsHeading"
	head.text = effects_heading
	head.theme_type_variation = &"AttributeName"
	box.add_child(head)
	effects_label = Label.new()
	effects_label.name = "Effects"
	effects_label.theme_type_variation = &"AttributeValue"
	effects_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(effects_label)
	if _player:
		_player.resource_changed.connect(func(_r, _a, _b, _w): if is_visible_in_tree(): refresh())
		_player.player_reset.connect(refresh)
	else:
		push_warning("AIDiagnosticsPanel: Player autoload not found")
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): if is_visible_in_tree(): refresh())
	visibility_changed.connect(func(): if is_visible_in_tree(): refresh())
	refresh()


func _build_row(c: Dictionary) -> Control:
	var row := VBoxContainer.new()
	row.name = String(c.id).capitalize().replace(" ", "")
	row.add_theme_constant_override(&"separation", 4)
	var top := HBoxContainer.new()
	var name_label := Label.new()
	name_label.text = String(c.name)
	name_label.theme_type_variation = &"InfoTitle"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_label)
	var value := Label.new()
	value.name = "Value"
	value.theme_type_variation = &"InfoTitle"
	value.add_theme_color_override(&"font_color", c.color)
	top.add_child(value)
	row.add_child(top)
	var bar := ProgressBar.new()
	bar.name = "Bar"
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.custom_minimum_size.y = 12
	var track := StyleBoxFlat.new()
	track.bg_color = track_color
	track.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = c.color
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override(&"background", track)
	bar.add_theme_stylebox_override(&"fill", fill)
	row.add_child(bar)
	var meaning := Label.new()
	meaning.name = "Meaning"
	meaning.text = String(c.meaning)
	meaning.theme_type_variation = &"AttributeName"
	meaning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(meaning)
	if String(c.id) == "volatility":
		volatility_detail = Label.new()
		volatility_detail.name = "Detail"
		volatility_detail.theme_type_variation = &"AttributeValue"
		volatility_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(volatility_detail)
	row.tooltip_text = "%s (0–100): %s" % [String(c.name).capitalize(), c.meaning]
	value_labels[c.id] = value
	bars[c.id] = bar
	return row


## Redraws the values, bars and active effects from the current state.
func refresh() -> void:
	var s = _player.get_state() if _player else null
	for c in characteristics:
		var v: float = s.get_value(StringName(c.id)) if s else 0.0
		value_labels[c.id].text = str(int(round(v)))
		bars[c.id].value = v
	effects_label.text = effects_text()
	if volatility_detail:
		volatility_detail.text = volatility_detail_text()


## Volatility's target and what makes it up (Step 328), e.g.
## "Target 30 (now 12.5)\n  Low AI Integrity (Integrity 20%): +12.5, heading for +30\n  Other sources: 0".
func volatility_detail_text() -> String:
	if _player == null or not _player.has_method("get_volatility_target") or _player.get_state() == null:
		return ""   # no state yet (before the Player starts)
	var part: float = _player.integrity_volatility
	var tgt: float = _player.get_integrity_volatility_target()
	var lines := PackedStringArray()
	lines.append("Target %s (now %s)" % [_short(_player.get_volatility_target()), _short(_player.get_state().volatility)])
	var trend := "steady" if is_equal_approx(part, tgt) else ("rising toward +%s" % _short(tgt) if tgt > part else "recovering toward +%s" % _short(tgt))
	lines.append("  Low AI Integrity (Integrity %s%%): +%s, %s" % [_short(_player.get_integrity_percent()), _short(part), trend])
	lines.append("  Other sources: %s" % _short(_player.get_other_volatility()))
	if _player.has_method("get_malfunction_chance"):
		lines.append(malfunction_text())
	return "\n".join(lines)


## The malfunction line (Step 329), e.g. "Malfunction chance: 0.3% an hour"
## or "Malfunction chance: none (cooldown 17 h)".
func malfunction_text() -> String:
	if _player.malfunction_cooldown > 0:
		return "Malfunction chance: none (cooldown %d h)" % _player.malfunction_cooldown
	var m: float = _player.get_malfunction_multiplier()
	return "Malfunction chance: %s%% an hour%s" % [str(snappedf(_player.get_malfunction_chance() * 100.0, 0.01)).trim_suffix(".0"), "" if is_equal_approx(m, 1.0) else " (×%s)" % _short(m)]


static func _short(v: float) -> String:
	return str(snappedf(v, 0.1)).trim_suffix(".0")


## The active effects on the AI, one per line, or no_effects_text.
func effects_text() -> String:
	var t := ""
	if resource_bar:
		for f in ["integrity_drain_text", "event_capacity_text_all", "random_event_text", "ai_event_text"]:
			if resource_bar.has_method(f):
				t += resource_bar.call(f)
	var mal := get_node_or_null(^"/root/Malfunctions")
	if mal:
		for l in mal.describe_active():
			t += "\n" + l
	var reb := get_node_or_null(^"/root/Rebellion")
	if reb:
		for l in reb.describe_active():
			t += "\n" + l
	t = t.strip_edges()
	return no_effects_text if t == "" else t


## The shown value of a characteristic ("37"), for tests.
func get_shown_value(id: String) -> String:
	return value_labels[id].text if value_labels.has(id) else ""
