extends Control
## The Simulation Laboratory (Phase 21, Step 399): a hidden developer screen,
## opened with Ctrl+Shift+L on the main menu.
##   Coefficients (400–402): every base gameplay coefficient, editable, with
##     search, per-row and global reset, and export / import of the balance
##     configuration (JSON in user://balance/).
##   Automated campaign (403–407): choose a playstyle, difficulty, archetype,
##     seed and day limit, and run it in a separate headless Godot process
##     (nothing rendered); the result appears when it finishes.
##   Batch campaigns (408–416): many campaigns with different seeds over the
##     chosen difficulties, archetypes and playstyles, in parallel headless
##     workers; then win rates, outcomes, upgrade frequency and timing, rarely
##     chosen upgrades, abnormally strong combinations and every problem, with
##     CSV export.

const MENU_SCENE := "res://scenes/main_menu.tscn"
const BALANCE := preload("res://scripts/simulation/lab/balance_config.gd")
const AUTO := preload("res://scripts/simulation/lab/auto_player.gd")
const CLI := "res://scripts/tools/sim_lab_cli.gd"
const LAB_DIR := "user://lab"
const BATCH := preload("res://scripts/simulation/lab/lab_batch.gd")
const ANALYSIS := preload("res://scripts/simulation/lab/lab_analysis.gd")

var balance: RefCounted
var search: LineEdit
var rows_box: VBoxContainer
var rows := {}                 # id -> {"spin", "mark"}
var path_edit: LineEdit
var balance_status: Label
var playstyle_select: OptionButton
var difficulty_select: OptionButton
var archetype_select: OptionButton
var seed_spin: SpinBox
var days_spin: SpinBox
var run_button: Button
var run_status: Label
var result_label: Label
var tabs: TabContainer

var worker_pid := -1
var batch: RefCounted
var batch_count: SpinBox
var batch_seed: SpinBox
var batch_days: SpinBox
var batch_workers: SpinBox
var batch_checks := {"difficulty": {}, "archetype": {}, "playstyle": {}}   # group -> id -> CheckBox
var batch_run: Button
var batch_cancel: Button
var batch_csv: Button
var batch_status: Label
var batch_report: RichTextLabel
var _batch_poll: Timer
var _out_path := ""
var _poll: Timer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	balance = BALANCE.new(get_tree())
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.035, 0.04)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [&"margin_left", &"margin_right"]:
		margin.add_theme_constant_override(side, 64)
	for side in [&"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, 32)
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 12)
	margin.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = "SIMULATION LABORATORY"
	title.add_theme_font_size_override(&"font_size", UiTokens.fs(36))
	title.add_theme_color_override(&"font_color", Color(0.961, 0.647, 0.141))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var back := _button(head, "BackButton", "Back to menu")
	back.pressed.connect(func(): get_tree().change_scene_to_file(MENU_SCENE))
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(tabs)
	_build_coefficients()
	_build_campaign()
	_build_batch()
	_poll = Timer.new()
	_poll.wait_time = 0.5
	_poll.timeout.connect(_check_worker)
	add_child(_poll)


func _button(parent: Control, n: String, label: String) -> Button:
	var b := Button.new()
	b.name = n
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	parent.add_child(b)
	return b


# ---- Coefficients (Steps 400–402) -----------------------------------------------

func _build_coefficients() -> void:
	var page := VBoxContainer.new()
	page.name = "Coefficients"
	page.add_theme_constant_override(&"separation", 8)
	tabs.add_child(page)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 8)
	page.add_child(bar)
	search = LineEdit.new()
	search.placeholder_text = "Search coefficients…"
	search.custom_minimum_size.x = 320
	search.text_changed.connect(func(_t): _filter())
	bar.add_child(search)
	var reset := _button(bar, "ResetAll", "Reset all")
	reset.pressed.connect(func():
		balance.reset_all()
		refresh_rows())
	path_edit = LineEdit.new()
	path_edit.text = "user://balance/balance.json"
	path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(path_edit)
	var exp := _button(bar, "ExportButton", "Export")
	exp.pressed.connect(export_balance)
	var imp := _button(bar, "ImportButton", "Import")
	imp.pressed.connect(import_balance)
	balance_status = Label.new()
	balance_status.name = "BalanceStatus"
	page.add_child(balance_status)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	rows_box = VBoxContainer.new()
	rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows_box)
	var group := ""
	for c in balance.list():
		if c.group != group:
			group = c.group
			var gl := Label.new()
			gl.text = group.to_upper()
			gl.add_theme_color_override(&"font_color", Color(0.55, 0.62, 0.68))
			rows_box.add_child(gl)
		var row := HBoxContainer.new()
		row.name = c.id
		row.add_theme_constant_override(&"separation", 12)
		var l := Label.new()
		l.text = c.label
		l.tooltip_text = c.id
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		l.custom_minimum_size.x = 520
		row.add_child(l)
		var spin := SpinBox.new()
		spin.allow_greater = true
		spin.allow_lesser = true
		spin.min_value = -1000000
		spin.max_value = 1000000
		spin.step = 1.0 if c.type == TYPE_INT else 0.0001
		spin.custom_minimum_size.x = 180
		spin.value = c.value
		spin.value_changed.connect(func(v): _on_edit(c.id, v))
		row.add_child(spin)
		var mark := Label.new()
		mark.custom_minimum_size.x = 160
		row.add_child(mark)
		var rb := _button(row, "Reset", "↺")
		rb.tooltip_text = "Back to the default"
		rb.pressed.connect(func():
			balance.set_value(c.id, balance.get_default(c.id))
			refresh_rows())
		rows_box.add_child(row)
		rows[c.id] = {"spin": spin, "mark": mark}
	refresh_rows()


func _on_edit(id: String, v: float) -> void:
	balance.set_value(id, v)
	_mark(id)
	balance_status.text = "%d coefficient(s) changed from the defaults (this session only until exported)." % balance.changed_ids().size()


func _mark(id: String) -> void:
	var d = balance.get_default(id)
	var cur = balance.get_value(id)
	rows[id].mark.text = "" if cur == d else "changed (was %s)" % str(d)


## Shows current values (after an import or reset).
func refresh_rows() -> void:
	for id in rows:
		rows[id].spin.set_value_no_signal(balance.get_value(id))
		_mark(id)
	balance_status.text = "%d coefficient(s) changed from the defaults." % balance.changed_ids().size()


func _filter() -> void:
	var q := search.text.to_lower()
	for id in rows:
		var row: Control = rows[id].spin.get_parent()
		row.visible = q == "" or id.to_lower().contains(q) or (row.get_child(0) as Label).text.to_lower().contains(q)


func export_balance() -> bool:
	var ok: bool = balance.export_file(path_edit.text)
	balance_status.text = ("Exported to " + ProjectSettings.globalize_path(path_edit.text)) if ok else "Export failed: can't write " + path_edit.text
	return ok


func import_balance() -> Dictionary:
	var r: Dictionary = balance.import_file(path_edit.text)
	refresh_rows()
	balance_status.text = ("Imported %d coefficient(s)%s." % [r.applied, "" if r.unknown.is_empty() else "; unknown: " + ", ".join(r.unknown)]) if r.ok else "Import failed: " + "; ".join(r.problems)
	return r


# ---- One automated campaign (Steps 403–407) -------------------------------------------

func _build_campaign() -> void:
	var page := VBoxContainer.new()
	page.name = "Automated campaign"
	page.add_theme_constant_override(&"separation", 10)
	tabs.add_child(page)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 16)
	page.add_child(grid)
	playstyle_select = _select(grid, "Automated player")
	for s in AUTO.load_styles():
		playstyle_select.add_item("%s — %s" % [s.name, s.description])
		playstyle_select.set_item_metadata(playstyle_select.item_count - 1, s.id)
	difficulty_select = _select(grid, "Difficulty")
	var dif := get_node_or_null(^"/root/Difficulty")
	for id in (dif.get_ids() if dif else PackedStringArray()):
		difficulty_select.add_item(dif.get_profile(id).name)
		difficulty_select.set_item_metadata(difficulty_select.item_count - 1, id)
	difficulty_select.select(maxi(0, Array(dif.get_ids()).find("normal")) if dif else 0)
	archetype_select = _select(grid, "Archetype")
	archetype_select.add_item("None (baseline)")
	archetype_select.set_item_metadata(0, "")
	var arc := get_node_or_null(^"/root/Archetypes")
	for id in (arc.get_ids() if arc else PackedStringArray()):
		archetype_select.add_item(arc.get_definition(id).name)
		archetype_select.set_item_metadata(archetype_select.item_count - 1, id)
	var l1 := Label.new(); l1.text = "Random seed"; grid.add_child(l1)
	seed_spin = SpinBox.new(); seed_spin.min_value = 0; seed_spin.max_value = 2147483647; seed_spin.value = 1; grid.add_child(seed_spin)
	var l2 := Label.new(); l2.text = "Day limit"; grid.add_child(l2)
	days_spin = SpinBox.new(); days_spin.min_value = 1; days_spin.max_value = 2000; days_spin.value = 400; grid.add_child(days_spin)
	run_button = _button(page, "RunButton", "Run headless campaign")
	run_button.custom_minimum_size = Vector2(320, 48)
	run_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	run_button.pressed.connect(run_headless)
	run_status = Label.new()
	run_status.name = "RunStatus"
	page.add_child(run_status)
	result_label = Label.new()
	result_label.name = "Result"
	result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(result_label)


func _select(grid: Control, label: String) -> OptionButton:
	var l := Label.new()
	l.text = label
	grid.add_child(l)
	var o := OptionButton.new()
	o.focus_mode = Control.FOCUS_NONE
	o.custom_minimum_size.x = 480
	grid.add_child(o)
	return o


func current_spec() -> Dictionary:
	return {"seed": int(seed_spin.value), "difficulty": String(difficulty_select.get_item_metadata(difficulty_select.selected)),
		"archetype": String(archetype_select.get_item_metadata(archetype_select.selected)),
		"playstyle": String(playstyle_select.get_item_metadata(playstyle_select.selected)), "max_days": int(days_spin.value)}


## Writes the job (with the current balance) and starts a headless worker.
func run_headless() -> int:
	if worker_pid > 0 and OS.is_process_running(worker_pid):
		return -1
	DirAccess.make_dir_recursive_absolute(LAB_DIR)
	var balance_path := LAB_DIR.path_join("job_balance.json")
	balance.export_file(balance_path)
	var job_path := LAB_DIR.path_join("job.json")
	_out_path = LAB_DIR.path_join("job_result.json")
	if FileAccess.file_exists(_out_path):
		DirAccess.remove_absolute(_out_path)
	var f := FileAccess.open(job_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"balance": ProjectSettings.globalize_path(balance_path), "campaigns": [current_spec()]}))
	f.close()
	worker_pid = OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", CLI,
		"--", "--job", ProjectSettings.globalize_path(job_path), "--out", ProjectSettings.globalize_path(_out_path)])
	run_button.disabled = worker_pid > 0
	run_status.text = "Running headless (process %d)…" % worker_pid if worker_pid > 0 else "Could not start the headless worker."
	result_label.text = ""
	_poll.start()
	return worker_pid


func _check_worker() -> void:
	if worker_pid > 0 and OS.is_process_running(worker_pid):
		return
	_poll.stop()
	run_button.disabled = false
	worker_pid = -1
	var d = JSON.parse_string(FileAccess.get_file_as_string(_out_path)) if FileAccess.file_exists(_out_path) else null
	if typeof(d) != TYPE_DICTIONARY or d.get("results", []).is_empty():
		run_status.text = "The headless worker finished without a result."
		return
	run_status.text = "Finished."
	result_label.text = describe(d.results[0])


static func describe(r: Dictionary) -> String:
	var lines := PackedStringArray()
	lines.append("%s on %s%s, seed %d: %s%s after %d days (%.1f s)" % [String(r.playstyle).capitalize(), String(r.difficulty).capitalize(),
		"" if String(r.archetype) == "" else " as " + String(r.archetype).capitalize(), int(r.seed),
		String(r.outcome).capitalize().to_upper(), "" if String(r.kind) == "" else " (%s)" % r.kind, int(r.days), float(r.get("wall_ms", 0)) / 1000.0])
	lines.append("Started in %s · %d upgrades bought · %d decisions · abilities: %s" % [r.start, r.purchases.size(), int(r.decisions), "none" if r.ability_uses.is_empty() else ", ".join(PackedStringArray(r.ability_uses.keys().map(func(k): return "%s ×%d" % [k, int(r.ability_uses[k])])))])
	var f: Dictionary = r.final
	lines.append("Final: Global Collapse %.1f%% · AI influence %.1f%% · trace %.1f%% · alert stage %d · Integrity %.0f%% · Exposure %.0f · score %d" % [f.global_collapse, f.global_ai_influence, f.trace, int(f.alert_stage), f.integrity, f.exposure, int(f.score)])
	if not r.errors.is_empty():
		lines.append("ERRORS: " + "; ".join(PackedStringArray(r.errors)))
	return "\n".join(lines)


# ---- Batch campaigns (Steps 408–416) --------------------------------------------------

func _build_batch() -> void:
	var page := VBoxContainer.new()
	page.name = "Batch campaigns"
	page.add_theme_constant_override(&"separation", 8)
	tabs.add_child(page)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	page.add_child(row)
	batch_count = _spin(row, "Campaigns", 1, 10000, 100)
	batch_seed = _spin(row, "First seed", 0, 2147483647, 1)
	batch_days = _spin(row, "Day limit", 1, 2000, 400)
	batch_workers = _spin(row, "Parallel workers", 1, 64, clampi(OS.get_processor_count() - 2, 1, 8))
	var dif := get_node_or_null(^"/root/Difficulty")
	var arc := get_node_or_null(^"/root/Archetypes")
	_checks(page, "difficulty", "Difficulties", Array(dif.get_ids()) if dif else [], func(id): return dif.get_profile(id).name, ["normal"])
	_checks(page, "archetype", "Archetypes", [""] + (Array(arc.get_ids()) if arc else []), func(id): return "None" if id == "" else arc.get_definition(id).name, [""])
	_checks(page, "playstyle", "Automated players", AUTO.load_styles().map(func(s): return s.id), func(id): return AUTO.get_style(id).name, AUTO.load_styles().map(func(s): return s.id))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override(&"separation", 12)
	page.add_child(buttons)
	batch_run = _button(buttons, "BatchRun", "Run batch")
	batch_run.custom_minimum_size = Vector2(200, 44)
	batch_run.pressed.connect(run_batch)
	batch_cancel = _button(buttons, "BatchCancel", "Cancel")
	batch_cancel.disabled = true
	batch_cancel.pressed.connect(func(): if batch: batch.cancel())
	batch_csv = _button(buttons, "BatchCsv", "Export CSV")
	batch_csv.disabled = true
	batch_csv.pressed.connect(export_batch_csv)
	batch_status = Label.new()
	batch_status.name = "BatchStatus"
	buttons.add_child(batch_status)
	batch_report = RichTextLabel.new()
	batch_report.name = "BatchReport"
	batch_report.bbcode_enabled = true
	batch_report.size_flags_vertical = Control.SIZE_EXPAND_FILL
	batch_report.selection_enabled = true
	page.add_child(batch_report)
	_batch_poll = Timer.new()
	_batch_poll.wait_time = 1.0
	_batch_poll.timeout.connect(_check_batch)
	add_child(_batch_poll)


func _spin(parent: Control, label: String, lo: float, hi: float, v: float) -> SpinBox:
	var l := Label.new()
	l.text = label
	parent.add_child(l)
	var s := SpinBox.new()
	s.min_value = lo
	s.max_value = hi
	s.value = v
	s.custom_minimum_size.x = 120
	parent.add_child(s)
	return s


func _checks(parent: Control, group: String, label: String, ids: Array, name_of: Callable, on: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	parent.add_child(row)
	var l := Label.new()
	l.text = label
	l.custom_minimum_size.x = 160
	row.add_child(l)
	for id in ids:
		var c := CheckBox.new()
		c.text = name_of.call(id)
		c.focus_mode = Control.FOCUS_NONE
		c.button_pressed = id in on
		row.add_child(c)
		batch_checks[group][id] = c


func _checked(group: String) -> Array:
	return batch_checks[group].keys().filter(func(id): return batch_checks[group][id].button_pressed)


## Step 408: starts a batch with the current settings and coefficients.
func run_batch() -> int:
	if batch and not batch.finished:
		return 0
	var specs: Array = BATCH.make_specs(int(batch_count.value), int(batch_seed.value), _checked("difficulty"), _checked("archetype"), _checked("playstyle"), int(batch_days.value))
	if specs.is_empty():
		batch_status.text = "Choose at least one difficulty, archetype and automated player."
		return 0
	DirAccess.make_dir_recursive_absolute(LAB_DIR)
	var balance_path := LAB_DIR.path_join("batch_balance.json")
	balance.export_file(balance_path)
	batch = BATCH.new()
	var n: int = batch.start(specs, int(batch_workers.value), balance_path)
	batch_run.disabled = true
	batch_cancel.disabled = false
	batch_csv.disabled = true
	batch_report.text = ""
	batch_status.text = "Running %d campaigns in %d headless workers…" % [specs.size(), n]
	_batch_poll.start()
	return n


func _check_batch() -> void:
	if batch == null:
		return
	if not batch.poll():
		batch_status.text = "%d / %d campaigns done · %d s" % [batch.done_count(), batch.specs.size(), int(batch.elapsed_seconds())]
		return
	_batch_poll.stop()
	batch_run.disabled = false
	batch_cancel.disabled = true
	batch_csv.disabled = false
	batch_status.text = "%s: %d campaigns in %d s · results in %s" % ["Cancelled" if batch.cancelled else "Finished", batch.results.size(), int(batch.elapsed_seconds()), ProjectSettings.globalize_path(batch.run_dir)]
	batch_report.text = report(batch.results)


## Step 416.
func export_batch_csv() -> PackedStringArray:
	if batch == null or not batch.finished:
		return PackedStringArray()
	var files: PackedStringArray = ANALYSIS.export_csv(batch.results, get_node("/root/Upgrades").get_ids(), batch.run_dir)
	batch_status.text = "Exported %d CSV files to %s" % [files.size(), ProjectSettings.globalize_path(batch.run_dir)]
	return files


## The batch report (Steps 409–415) as BBCode tables.
func report(results: Array) -> String:
	var A = ANALYSIS
	var up := get_node("/root/Upgrades")
	var s := "[b]%d campaigns[/b] · overall win rate %d%% · average length %.0f days\n" % [results.size(), roundi(A.overall_win_rate(results) * 100.0), A.average_days(results)]
	var oc: Dictionary = A.outcome_counts(results)
	s += "Endings: " + ", ".join(PackedStringArray(oc.keys().map(func(k): return "%s %d" % [String(k).capitalize(), oc[k]]))) + "\n\n"
	for field in ["difficulty", "archetype", "playstyle"]:
		s += "[b]Win rate by %s[/b]\n[table=4]" % field
		for g in A.win_rates(results, field):
			s += "[cell]%s  [/cell][cell]%d campaigns  [/cell][cell]%d wins  [/cell][cell]%d%%[/cell]" % [String(g.key).capitalize() if g.key != "" else "None", g.campaigns, g.wins, roundi(g.rate * 100.0)]
		s += "[/table]\n\n"
	var stats: Array = A.upgrade_stats(results, up.get_ids())
	s += "[b]Upgrades: how often and when[/b] (share of campaigns · average day bought)\n[table=3]"
	for st in stats:
		s += "[cell]%s  [/cell][cell]%d%%  [/cell][cell]%s[/cell]" % [up.get_definition(st.id).name, roundi(st.share * 100.0), "never" if st.avg_day < 0 else "day %.0f" % st.avg_day]
	s += "[/table]\n\n"
	var rare: Array = A.rarely_selected(stats)
	s += "[b]Almost never selected[/b] (under %d%% of campaigns): %s\n\n" % [roundi(A.RARE_SHARE * 100.0), "none" if rare.is_empty() else ", ".join(PackedStringArray(rare.map(func(x): return "%s (%d)" % [up.get_definition(x.id).name, x.campaigns])))]
	var combos: Array = A.strong_combinations(results)
	s += "[b]Abnormally strong combinations[/b] (≥%d campaigns, ≥%d%% wins, %d+ points above overall)\n" % [A.COMBO_MIN_CAMPAIGNS, roundi(A.COMBO_MIN_RATE * 100.0), roundi(A.COMBO_MIN_LIFT * 100.0)]
	s += "none\n\n" if combos.is_empty() else "\n".join(PackedStringArray(combos.slice(0, 20).map(func(c): return "%s + %s: %d%% of %d (+%d)" % [up.get_definition(c.a).name, up.get_definition(c.b).name, roundi(c.rate * 100.0), c.campaigns, roundi(c.lift * 100.0)]))) + "\n\n"
	var probs: Array = A.problems(results)
	s += "[b]Problems[/b] (errors, invalid states, unfinished): %s" % ("none" if probs.is_empty() else "\n" + "\n".join(PackedStringArray(probs.map(func(p): return "seed %d (%s, %s, %s): %s" % [int(p.seed), p.difficulty, p.archetype if p.archetype != "" else "none", p.playstyle, p.problem]))))
	return s
