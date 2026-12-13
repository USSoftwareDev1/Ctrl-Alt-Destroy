extends PanelContainer
## Intel screen: the event history (Step 304). Every random event that has
## happened this game, newest first: the day, the event, where (the world, a
## continent or its countries), MAJOR and follow-up marks, its description,
## the player's decision for choice events (or "awaiting decision"), and its
## gameplay effects.
##
## UI only: everything comes from EventManager.get_history(). Opened and
## closed by the Event History button on the Intel screen; rebuilt while open
## whenever an event occurs or a decision is made. A new game starts empty.

@export var title_text: String = "Event History"
@export var empty_text: String = "No events yet. Random events appear here as they happen."
@export var row_font_size: int = 14

const KIND_PREFIX := {"benefit": "+ ", "cost": "− ", "drawback": "! "}

var title_label: Label
var summary_label: Label
var rows: VBoxContainer

var _ev: Node
var _dirty := true


func _ready() -> void:
	theme_type_variation = &"PromptPanel"
	var sb = get_theme_stylebox(&"panel", &"PromptPanel")
	if sb is StyleBoxFlat:
		sb = sb.duplicate()
		sb.bg_color.a = 1.0
		add_theme_stylebox_override(&"panel", sb)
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
	_ev = get_node_or_null(^"/root/EventManager")
	if _ev:
		_ev.events_evaluated.connect(func(_d, _e, _t): _dirty = true)
		_ev.choice_resolved.connect(func(_c, _o): _dirty = true)
		_ev.events_loaded.connect(func(_n): _dirty = true)
	var world := get_node_or_null(^"/root/WorldState")
	if world:
		world.world_reset.connect(func(): _dirty = true)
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
	var entries := build_entries(_ev)
	var majors: int = entries.filter(func(e): return e.major).size()
	summary_label.text = "%d event%s  ·  %d major  ·  %d decision%s made" % [entries.size(), "" if entries.size() == 1 else "s", majors,
		entries.filter(func(e): return e.decision != "").size(), "" if entries.filter(func(e): return e.decision != "").size() == 1 else "s"]
	if entries.is_empty():
		rows.add_child(_row(empty_text, &"AttributeName"))
	for e in entries:
		for line in describe_entry(e):
			rows.add_child(_row(line[0], line[1]))
		rows.add_child(_row(" ", &"AttributeName"))


## The history as display entries, newest first. A country event's countries
## on the same day are one entry. Each: {"day", "name", "where", "major",
## "parent", "description", "decision" (label, "" if none), "awaiting",
## "effects": [{"text", "kind"}]}.
static func build_entries(ev: Node) -> Array:
	var out := []
	if ev == null:
		return out
	var intel := ev.get_node_or_null(^"/root/Intel")
	var groups := {}
	for h in ev.get_history():
		var d = ev.get_definition(h.name)
		var key := ""
		if h.has("countries") or h.get("continent", "") != "":
			key = "%d|%s|%d|%s" % [h.day, h.name, out.size(), h.get("continent", "")]   # one entry each
		else:
			key = "%d|%s|%s|%s" % [h.day, h.name, h.get("follow_up_of", ""), str(h.get("choice_id", ""))]
		if groups.has(key):
			groups[key].country_ids.append(h.country)
			continue
		var e := {"day": h.day, "name": h.name, "major": h.get("major", false), "parent": h.get("follow_up_of", ""),
			"description": d.description if d else "", "decision": "", "awaiting": false, "effects": [], "country_ids": [],
			"continent": h.get("continent", ""), "count": h.get("countries", []).size()}
		if h.get("country", "") != "":
			e.country_ids.append(h.country)
		if h.has("decision"):
			e.decision = h.decision.label
			if d:
				e.effects = ev.describe_effects(d, d.options[h.decision.option].effects, d.options[h.decision.option].get("opposition_changes", {}))
				for r in h.decision.get("resources", {}):
					var v := float(h.decision.resources[r])
					if not is_zero_approx(v):
						var labels: Dictionary = load("res://scripts/simulation/player_state.gd").LABELS
						e.effects.push_front({"text": "%s %s%s" % [labels.get(StringName(r), r), "+" if v > 0.0 else "−", str(snappedf(absf(v), 0.01)).trim_suffix(".0")], "kind": ("drawback" if v > 0.0 else "benefit") if String(r) == "exposure" else ("benefit" if v > 0.0 else "cost")})
		elif d and d.is_choice():
			e.awaiting = true
		elif d:
			e.effects = ev.describe_effects(d)
		groups[key] = e
		out.append(e)
	for e in out:
		if e.continent != "":
			e["where"] = "%s (%d countries)" % [e.continent, e.count]
		elif not e.country_ids.is_empty():
			e["where"] = ", ".join(PackedStringArray(e.country_ids.map(func(c): return intel.country_name(c) if intel else c)))
		else:
			e["where"] = "Worldwide (%d countries)" % e.count
	out.reverse()
	return out


## One entry as rows: [[text, theme variation], ...]:
##   "Day 12  ·  Solar Flare  ·  Worldwide (59 countries)  ·  MAJOR"
##   "  A fictional solar flare scrambles satellites."
##   "  Follow-up of Quake"
##   "  Decision: Harvest it"            (or "  Awaiting decision")
##   "  ! All AI upkeep +10% world-wide for 6 h"
static func describe_entry(e: Dictionary) -> Array:
	var out := [["Day %d  ·  %s  ·  %s%s" % [e.day, e.name, e.where, "  ·  MAJOR" if e.major else ""], &"AttributeValue"]]
	if e.description != "":
		out.append(["  " + e.description, &"AttributeName"])
	if e.parent != "":
		out.append(["  Follow-up of " + e.parent, &"AttributeName"])
	if e.decision != "":
		out.append(["  Decision: " + e.decision, &"AttributeName"])
	elif e.awaiting:
		out.append(["  Awaiting decision", &"AttributeName"])
	for f in e.effects:
		out.append(["  " + KIND_PREFIX.get(f.kind, "") + f.text, &"AttributeName"])
	return out


## The rows currently shown, as plain text (for tests and tools).
func get_row_texts() -> Array:
	return rows.get_children().map(func(r): return r.text)


func _row(text: String, variation: StringName) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = variation
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override(&"font_size", UiTokens.fs(row_font_size))
	return l
