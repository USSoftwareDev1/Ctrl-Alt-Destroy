extends PanelContainer
## The end of a campaign (Phase 18, Steps 363–367), UI only. Shown when the
## GameOutcomeManager declares an ending:
##   1. a short narrative sequence in the ending's colour, line by line, with
##      the ending's own cue (synthesised tones from data/rules/outcomes.json);
##      click Skip (or wait) to continue;
##   2. the results: the ending, the final score and how it was made, the final
##      global statistics (363), purchased upgrades and active synergies (364),
##      the timeline of major events (365), the score (366), and buttons to
##      start a new game or return to the main menu (367).
## Covers the whole screen and blocks the game beneath it.

signal new_game_requested()
signal main_menu_requested()

const MAIN_MENU := "res://scenes/main_menu.tscn"
const NEW_GAME := "res://scenes/new_game.tscn"

## Seconds between narrative lines, and after the last one (real time; presentation only).
@export var line_seconds: float = 1.6
@export var cue_volume_db: float = -8.0

var title_label: Label
var narrative_label: Label
var skip_button: Button
var results_box: VBoxContainer
var heading_label: Label
var reason_label: Label
var score_label: Label
var score_parts_label: Label
var stats_grid: GridContainer
var upgrades_label: Label
var synergies_label: Label
var timeline_label: Label
var new_game_button: Button
var menu_button: Button
var cue: AudioStreamPlayer
var ending_id := ""

var _outcome: Node
var _narrative: VBoxContainer
var _lines: Array = []
var _shown := 0
var _timer: Timer


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = Color(0.03, 0.035, 0.04)
	add_child(backdrop)
	cue = AudioStreamPlayer.new()
	cue.name = "EndingCue"
	cue.volume_db = cue_volume_db
	add_child(cue)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_next_line)
	add_child(_timer)
	_build_narrative()
	_build_results()
	_outcome = get_node_or_null(^"/root/GameOutcomeManager")
	if _outcome:
		_outcome.outcome_declared.connect(show_outcome)
		if _outcome.is_over():
			show_outcome(String(_outcome.outcome.id))


func _build_narrative() -> void:
	_narrative = VBoxContainer.new()
	_narrative.name = "Narrative"
	_narrative.alignment = BoxContainer.ALIGNMENT_CENTER
	_narrative.add_theme_constant_override(&"separation", 24)
	add_child(_narrative)
	title_label = Label.new()
	title_label.name = "EndingTitle"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override(&"font_size", 64)
	_narrative.add_child(title_label)
	narrative_label = Label.new()
	narrative_label.name = "NarrativeText"
	narrative_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	narrative_label.add_theme_font_size_override(&"font_size", 26)
	_narrative.add_child(narrative_label)
	skip_button = Button.new()
	skip_button.name = "SkipButton"
	skip_button.text = "Continue ›"
	skip_button.focus_mode = Control.FOCUS_NONE
	skip_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	skip_button.pressed.connect(show_results)
	_narrative.add_child(skip_button)


func _build_results() -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "Results"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in [&"margin_left", &"margin_right"]:
		margin.add_theme_constant_override(side, 160)
	for side in [&"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, 48)
	scroll.add_child(margin)
	results_box = VBoxContainer.new()
	results_box.add_theme_constant_override(&"separation", 14)
	margin.add_child(results_box)
	heading_label = _text(results_box, "Heading", 44)
	reason_label = _text(results_box, "Reason", 18)
	score_label = _text(results_box, "Score", 32)
	score_parts_label = _text(results_box, "ScoreParts", 15)
	_section("FINAL STATISTICS")
	stats_grid = GridContainer.new()
	stats_grid.name = "Stats"
	stats_grid.columns = 6
	stats_grid.add_theme_constant_override(&"h_separation", 28)
	results_box.add_child(stats_grid)
	_section("UPGRADES")
	upgrades_label = _text(results_box, "Upgrades", 15)
	_section("ACTIVE SYNERGIES")
	synergies_label = _text(results_box, "Synergies", 15)
	_section("TIMELINE")
	timeline_label = _text(results_box, "Timeline", 15)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override(&"separation", 20)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	results_box.add_child(buttons)
	new_game_button = _button(buttons, "NewGameButton", "New game")
	new_game_button.pressed.connect(request_new_game)
	menu_button = _button(buttons, "MainMenuButton", "Main menu")
	menu_button.pressed.connect(request_main_menu)
	scroll.visible = false


func _text(parent: Control, n: String, font_size: int) -> Label:
	var l := Label.new()
	l.name = n
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override(&"font_size", font_size)
	parent.add_child(l)
	return l


func _section(title: String) -> void:
	var l := _text(results_box, title.capitalize().replace(" ", ""), 20)
	l.text = title
	l.add_theme_color_override(&"font_color", Color(0.55, 0.62, 0.68))


func _button(parent: Control, n: String, label: String) -> Button:
	var b := Button.new()
	b.name = n
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(240, 52)
	parent.add_child(b)
	return b


# ---- Showing an ending -----------------------------------------------------------

func show_outcome(id: String) -> void:
	ending_id = id
	var e: Dictionary = _outcome.get_ending(id)
	var col := Color.from_string(String(e.get("color", "#ffffff")), Color.WHITE)
	title_label.text = String(e.get("title", id)).to_upper()
	title_label.add_theme_color_override(&"font_color", col)
	heading_label.add_theme_color_override(&"font_color", col)
	_lines = e.get("narrative", [])
	_shown = 0
	narrative_label.text = ""
	_narrative.visible = true
	get_node("Results").visible = false
	visible = true
	cue.stream = make_cue(PackedFloat32Array(e.get("tones", [])), _outcome.tone_seconds)
	cue.play()
	_fill_results()
	_next_line()


func _next_line() -> void:
	if not _narrative.visible:
		return
	if _shown >= _lines.size():
		_timer.start(line_seconds)
		_timer.timeout.disconnect(_next_line)
		_timer.timeout.connect(_on_sequence_done, CONNECT_ONE_SHOT)
		return
	_shown += 1
	narrative_label.text = "\n".join(_lines.slice(0, _shown))
	_timer.start(line_seconds)


func _on_sequence_done() -> void:
	if not _timer.timeout.is_connected(_next_line):
		_timer.timeout.connect(_next_line)
	show_results()


## Ends the narrative sequence and shows the results.
func show_results() -> void:
	_timer.stop()
	narrative_label.text = "\n".join(_lines)
	_narrative.visible = false
	get_node("Results").visible = true


func is_showing_results() -> bool:
	return visible and get_node("Results").visible


func _fill_results() -> void:
	var o: Dictionary = _outcome.outcome
	var e: Dictionary = _outcome.get_ending(ending_id)
	heading_label.text = "%s — %s" % [String(e.get("title", "")).to_upper(), kind_text(String(e.get("kind", "")))]
	reason_label.text = "%s.  %s.  %s" % [String(o.get("reason", "")), String(e.get("summary", "")).trim_suffix("."), String(o.get("time", ""))]
	score_label.text = "FINAL SCORE  %d" % int(o.get("score", 0))
	var parts := PackedStringArray()
	for p in o.get("score_parts", []):
		parts.append("%s  %s%d" % [String(p.label), "+" if int(p.points) >= 0 else "", int(p.points)])
	score_parts_label.text = "   ·   ".join(parts)
	for c in stats_grid.get_children():
		stats_grid.remove_child(c)
		c.queue_free()
	for st in o.get("stats", []):
		var name_l := Label.new()
		name_l.text = String(st.label)
		name_l.add_theme_color_override(&"font_color", Color(0.6, 0.66, 0.7))
		stats_grid.add_child(name_l)
		var val := Label.new()
		val.text = String(st.text)
		stats_grid.add_child(val)
	upgrades_label.text = upgrades_text(o.get("upgrades", []))
	var syn: Array = o.get("synergies", [])
	synergies_label.text = "None" if syn.is_empty() else ", ".join(PackedStringArray(syn.map(func(s): return String(s.name))))
	var tl := PackedStringArray()
	for t in o.get("timeline", []):
		tl.append("%s   %s" % [String(t.time), String(t.text)])
	timeline_label.text = "Nothing recorded." if tl.is_empty() else "\n".join(tl)


static func kind_text(kind: String) -> String:
	return {"victory": "VICTORY", "defeat": "DEFEAT", "secret": "SECRET ENDING", "stalemate": "STALEMATE"}.get(kind, kind.to_upper())


## "12 upgrades" then one line per category: "Processing (3): A, B, C".
static func upgrades_text(ups: Array) -> String:
	if ups.is_empty():
		return "None purchased."
	var by_cat := {}
	var order := []
	for u in ups:
		var c := String(u.category)
		if not by_cat.has(c):
			by_cat[c] = PackedStringArray()
			order.append(c)
		by_cat[c].append(String(u.name) + ("" if int(u.level) <= 1 else " (level %d)" % int(u.level)))
	var lines := PackedStringArray(["%d upgrades" % ups.size()])
	for c in order:
		lines.append("%s (%d): %s" % [c, by_cat[c].size(), ", ".join(by_cat[c])])
	return "\n".join(lines)


# ---- Buttons (Step 367) -----------------------------------------------------------

## Resets every system for a fresh campaign and opens the new-game screen
## (difficulty; Phase 19).
func request_new_game() -> void:
	if _outcome:
		_outcome.new_game()
	visible = false
	new_game_requested.emit()
	var tree := get_tree()
	if tree and tree.current_scene and tree.current_scene.is_ancestor_of(self):
		tree.change_scene_to_file(NEW_GAME)


## Resets every system and goes to the main menu.
func request_main_menu() -> void:
	if _outcome:
		_outcome.new_game()
	visible = false
	main_menu_requested.emit()
	var tree := get_tree()
	if tree and tree.current_scene and tree.current_scene.is_ancestor_of(self):
		tree.change_scene_to_file(MAIN_MENU)


## The ending's cue: its tones in sequence, sine waves with a soft attack and
## release, 16-bit mono (synthesised: real sound design comes with the audio batch).
static func make_cue(tones: PackedFloat32Array, seconds: float) -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	for f in tones:
		var n := int(rate * seconds)
		for i in n:
			var env := minf(1.0, i / (rate * 0.02)) * minf(1.0, (n - i) / (rate * 0.12))
			var s := int(clampf(sin(TAU * f * i / rate) * 0.5 * env, -1.0, 1.0) * 32767.0)
			data.append(s & 0xFF)
			data.append((s >> 8) & 0xFF)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w
