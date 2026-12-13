extends PanelContainer
## AI Lab: the Synergies & Conflicts panel. Lists every synergy
## (data/rules/synergies.json), active ones first, each with its status, its
## effects and its requirements (owned, not owned or disabled); then every
## conflict (anti-synergy, data/rules/anti_synergies.json) with whether it is
## in force, its result, its penalty and what it depends on.
##
## UI only: everything comes from the Synergies global. Opened and closed by
## the Synergies button in the AI Lab; kept up to date while open (it
## rebuilds whenever a synergy switches or an upgrade changes).

@export var title_text: String = "Synergies & Conflicts"
@export var conflicts_heading: String = "CONFLICTS"
## Shown when synergies.json lists none.
@export var empty_text: String = "No synergies defined yet (data/rules/synergies.json)."
@export var row_font_size: int = 14

var title_label: Label
var summary_label: Label
var rows: VBoxContainer

var _syn: Node
var _anti: Node
var _up: Node
var _dirty := true


func _ready() -> void:
	theme_type_variation = &"PromptPanel"
	# Same look as the prompts, but fully opaque so research nodes behind it
	# don't show through.
	var sb = get_theme_stylebox(&"panel", &"PromptPanel")
	if sb is StyleBoxFlat:
		sb = sb.duplicate()
		sb.bg_color.a = 1.0
		add_theme_stylebox_override(&"panel", sb)
	_syn = get_node_or_null(^"/root/Synergies")
	_up = get_node_or_null(^"/root/Upgrades")
	_anti = get_node_or_null(^"/root/AntiSynergies")
	if _anti:
		_anti.conflict_changed.connect(func(_id, _on): _dirty = true)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 8)
	add_child(box)
	title_label = Label.new()
	title_label.name = "Title"
	title_label.text = title_text
	title_label.theme_type_variation = &"PromptTitle"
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
	rows.add_theme_constant_override(&"separation", 2)
	scroll.add_child(rows)
	if _syn:
		_syn.synergy_changed.connect(func(_id, _on): _dirty = true)
		_syn.synergies_loaded.connect(func(_n): _dirty = true)
	if _up:
		for s in ["level_gained", "level_lost"]:
			_up.connect(s, func(_a, _b, _c): _dirty = true)
		_up.disabled_changed.connect(func(_a, _b, _c): _dirty = true)
		_up.owned_reset.connect(func(): _dirty = true)
	visibility_changed.connect(func(): _dirty = true)


func _process(_delta: float) -> void:
	if visible and _dirty:
		refresh()


## Rebuilds the list.
func refresh() -> void:
	_dirty = false
	for r in rows.get_children():
		rows.remove_child(r)
		r.queue_free()
	var ids: Array = Array(_syn.get_ids()) if _syn else []
	var active: Array = ids.filter(func(id): return _syn.is_active(id))
	var conflicts: Array = Array(_anti.get_ids()) if _anti else []
	var in_force: Array = conflicts.filter(func(c): return _anti.is_active(c) and _anti.get_definition(c).exclusive_group == "")
	summary_label.text = "%d of %d synergies active   ·   %d conflict%s in force" % [active.size(), ids.size(), in_force.size(), "" if in_force.size() == 1 else "s"]
	if ids.is_empty():
		rows.add_child(_row(empty_text, &"AttributeName"))
	for id in active + ids.filter(func(i): return not _syn.is_active(i)):
		for line in describe(id):
			rows.add_child(_row(line[0], line[1]))
		rows.add_child(_row(" ", &"AttributeName"))
	if conflicts.is_empty():
		return
	rows.add_child(_row(conflicts_heading, &"AttributeValue"))
	for c in in_force + conflicts.filter(func(x): return not in_force.has(x)):
		for line in describe_conflict(c):
			rows.add_child(_row(line[0], line[1]))
		rows.add_child(_row(" ", &"AttributeName"))


## One synergy as rows: [[text, theme variation], ...]:
##   "Swarm Logic   ACTIVE"           (or "INACTIVE")
##   "  Parallel processes share one mind."       (description, if any)
##   "  Effect: +15% Passive Data generation"
##   "  Requires: ✓ Parallel Thought   ✗ Autonomous Learning (not owned)"
func describe(id: String) -> Array:
	var d: Dictionary = _syn.get_definition(id)
	var on: bool = _syn.is_active(id)
	var out := [["%s   %s" % [d.name, "ACTIVE" if on else "INACTIVE"], &"AttributeValue" if on else &"AttributeName"]]
	if d.description != "":
		out.append(["  " + d.description, &"AttributeName"])
	out.append(["  Effect: " + _syn.describe_effects(id), &"AttributeValue" if on else &"AttributeName"])
	var missing := {}
	for m in _syn.get_missing(id):
		missing[m.upgrade] = m.why
	var req := PackedStringArray()
	for r in d.requires:
		var n: String = _up.get_definition(r).name if _up and _up.has_upgrade(r) else r
		req.append(("✗ %s (%s)" % [n, missing[r]]) if missing.has(r) else ("✓ " + n))
	out.append(["  Requires: " + "   ".join(req), &"AttributeName"])
	return out


## One conflict as rows:
##   "Compute Exhaustion   IN FORCE"   (or "INACTIVE", or "ENFORCED")
##   "  Result: Ability strength −20% while Compute is below 10% of max Compute"
##   "  Penalty: −20% Ability strength"
##   "  Depends on: ✓ while Compute < 10% of Max Compute"
func describe_conflict(id: String) -> Array:
	var d: Dictionary = _anti.get_definition(id)
	var on: bool = _anti.is_active(id)
	var state := "ENFORCED" if d.exclusive_group != "" else ("IN FORCE" if on else "INACTIVE")
	var out := [["%s   %s" % [d.name, state], &"WarningText" if on and d.exclusive_group == "" else &"AttributeName"]]
	out.append(["  Result: " + d.result, &"AttributeName"])
	var pen: String = _anti.describe_effects(id)
	if pen != "":
		out.append(["  Penalty: " + pen, &"AttributeName"])
	var req: Array = _anti.describe_requirements(id).map(func(r): return ("✓ " if r[1] else "✗ ") + r[0])
	if not req.is_empty():
		out.append(["  Depends on: " + "   ".join(req), &"AttributeName"])
	return out


## The rows' texts, in order (for tests and tools).
func get_row_texts() -> Array:
	return rows.get_children().map(func(l): return l.text)


func _row(text: String, variation: StringName) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = variation
	l.add_theme_font_size_override(&"font_size", UiTokens.fs(row_font_size))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
