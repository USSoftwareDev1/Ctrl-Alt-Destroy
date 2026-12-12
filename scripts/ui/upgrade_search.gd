extends VBoxContainer
## Upgrade search for the AI Lab (Phase 23, Step 443). Typing searches every
## upgrade's name and description (case-insensitive); the matches are listed
## under the field with their research category. In the open tree, nodes
## that don't match fade back so the matches stand out. Clicking a result
## opens its category and selects it (its details appear in the side panel).
## UI only.

const T := preload("res://scripts/ui/design/ui_tokens.gd")

@export var max_results := 6

var field: LineEdit
var results: VBoxContainer
var tree: Control
var tabs: Node
var matches: PackedStringArray = []
var _upgrades: Node


func _ready() -> void:
	add_theme_constant_override(&"separation", 4)
	_upgrades = get_node_or_null(^"/root/Upgrades")
	field = LineEdit.new()
	field.name = "Field"
	field.placeholder_text = "Search upgrades…"
	field.clear_button_enabled = true
	field.text_changed.connect(search)
	add_child(field)
	results = VBoxContainer.new()
	results.name = "Results"
	results.add_theme_constant_override(&"separation", 2)
	add_child(results)
	if tabs and tabs.has_signal("tab_changed"):
		tabs.tab_changed.connect(func(_i): _highlight.call_deferred(field.text.strip_edges() != ""))


## Runs a search and updates the list and the tree highlighting.
func search(query: String) -> PackedStringArray:
	matches = find(query)
	for c in results.get_children():
		c.queue_free()
	var q := query.strip_edges()
	for i in mini(matches.size(), max_results):
		var id := matches[i]
		var d = _upgrades.get_definition(id)
		var b := Button.new()
		b.theme_type_variation = &"HeaderButton"
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "%s   ·   %s" % [d.name, d.category]
		b.clip_text = true
		b.custom_minimum_size = Vector2(0, 30)
		b.pressed.connect(open.bind(id))
		results.add_child(b)
	if q != "" and matches.is_empty():
		results.add_child(T.label("No upgrade matches.", 13, T.TEXT_MUTED, "ui_medium"))
	elif matches.size() > max_results:
		results.add_child(T.label("+%d more" % (matches.size() - max_results), 12, T.TEXT_MUTED, "mono"))
	_highlight(q != "")
	return matches


## Upgrade ids whose name or description contains the query.
func find(query: String) -> PackedStringArray:
	var out := PackedStringArray()
	var q := query.strip_edges().to_lower()
	if q == "" or _upgrades == null:
		return out
	for id in _upgrades.get_ids():
		var d = _upgrades.get_definition(id)
		if d == null:
			continue
		if String(d.name).to_lower().contains(q) or String(d.description).to_lower().contains(q):
			out.append(id)
	return out


## Opens a result: its category tab, then selects the node.
func open(id: String) -> void:
	var d = _upgrades.get_definition(id)
	if d == null:
		return
	if tabs and tabs.has_method("select_category"):
		tabs.select_category(String(d.category))
	elif tree and tree.has_method("set_category"):
		tree.set_category(String(d.category))
	if tree and tree.has_method("select"):
		tree.select(id)
	_highlight.call_deferred(true)


func _highlight(active: bool) -> void:
	if tree == null or not tree.has_method("get_nodes"):
		return
	for n in tree.get_nodes():
		var hit: bool = not active or matches.has(String(n.get("upgrade_id")))
		n.self_modulate = Color(1, 1, 1, 1.0 if hit else 0.22)
