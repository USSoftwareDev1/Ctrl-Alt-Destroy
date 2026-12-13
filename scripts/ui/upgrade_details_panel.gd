extends Panel
## The right-hand panel's upgrade view: details of the research node selected
## in the AI Lab, with Buy and Devolve buttons.
##
## UI only. It covers the country details while the AI Lab screen is shown
## (lab_view visible) and hides otherwise, so the World screen's right-hand
## panel is unchanged. With nothing selected it reads "No upgrade selected".
## For the selected upgrade it shows its name, category and tier, then the
## same details as the node's tooltip (description, level, effects with exact
## results, requirements and current state), kept up to date while shown.
##
## Buy (Upgrades.purchase) is enabled only while the upgrade is available and
## you have enough Data; its text shows the cost, and the research time if it
## has one. Devolve (Upgrades.devolve) is enabled only while the upgrade can be
## devolved; its text shows the refund and its tooltip says why it can't.

## The research tree whose selection is shown.
@export var tree: Control
## The AI Lab view: this panel shows only while it is visible.
@export var lab_view: Control
@export var empty_text: String = "No upgrade selected"
@export var empty_hint: String = "Click a research node to see its details."
## Category and tier line (%s = category, %d = tier).
@export var meta_format: String = "%s  ·  Tier %d"
## Buy button text (%s = cost).
@export var buy_format: String = "Buy   %s Data"
## Buy button text for upgrades with research time (%s = cost, %d = hours).
@export var research_buy_format: String = "Research   %s Data  ·  %dh"
## Buy button text once owned at the maximum level.
@export var owned_text: String = "Owned"
## Devolve button text (%s = refund).
@export var devolve_format: String = "Devolve   +%s Data"
@export var devolve_not_owned: String = "Not owned."
@export var devolve_needed: String = "Needed by %s; devolve that first."
@export var devolve_researching: String = "Still researching."

var title_label: Label
var meta_label: Label
var body_label: Label
var dossier: VBoxContainer
var buy_button: Button
var devolve_button: Button

var _upgrades: Node
var _player: Node


func _ready() -> void:
	_upgrades = get_node_or_null(^"/root/Upgrades")
	_player = get_node_or_null(^"/root/Player")
	_build()
	if lab_view:
		lab_view.visibility_changed.connect(_sync_visible)
	if tree:
		tree.selection_changed.connect(func(_id): refresh())
	buy_button.pressed.connect(_on_buy)
	devolve_button.pressed.connect(_on_devolve)
	_sync_visible()
	refresh()


func _build() -> void:
	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(margin)
	var box := VBoxContainer.new()
	box.name = "Content"
	box.add_theme_constant_override(&"separation", 10)
	margin.add_child(box)
	title_label = _label("Title", &"InfoTitle")
	meta_label = _label("Meta", &"AttributeName")
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body_label = _label("Body", &"PromptText")
	body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(title_label)
	box.add_child(meta_label)
	box.add_child(scroll)
	# visual-first pass: the dossier shows the upgrade as pictures; the text
	# body stays (hidden) as the full wording and for the empty-state hint
	var inner := VBoxContainer.new()
	inner.name = "Inner"
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(inner)
	inner.add_child(body_label)
	dossier = preload("res://scripts/ui/components/upgrade_dossier.gd").new()
	dossier.name = "Dossier"
	dossier.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_child(dossier)
	meta_label.visible = false
	buy_button = Button.new()
	buy_button.name = "BuyButton"
	buy_button.focus_mode = Control.FOCUS_NONE
	buy_button.custom_minimum_size.y = 40
	box.add_child(buy_button)
	devolve_button = Button.new()
	devolve_button.name = "DevolveButton"
	devolve_button.focus_mode = Control.FOCUS_NONE
	devolve_button.custom_minimum_size.y = 36
	box.add_child(devolve_button)


func _label(n: String, variation: StringName) -> Label:
	var l := Label.new()
	l.name = n
	l.theme_type_variation = variation
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _sync_visible() -> void:
	visible = lab_view == null or lab_view.is_visible_in_tree()


func _process(_delta: float) -> void:
	if visible:
		refresh()


func _selected_node() -> BaseButton:
	if tree == null or tree.selected_id == "":
		return null
	return tree.get_node_for(tree.selected_id)


## Re-reads the selected upgrade (cheap: labels only change when their text does).
func refresh() -> void:
	var n := _selected_node()
	var d = _upgrades.get_definition(n.upgrade_id) if n and _upgrades else null
	if d == null:
		_set_text(title_label, empty_text)
		title_label.theme_type_variation = &"InfoEmpty"
		_set_text(meta_label, "")
		_set_text(body_label, empty_hint)
		body_label.visible = true
		dossier.visible = false
		buy_button.visible = false
		devolve_button.visible = false
		return
	title_label.theme_type_variation = &"InfoTitle"
	_set_text(title_label, d.name)
	_set_text(meta_label, meta_format % [d.category, d.tier])
	# The node's tooltip without its first line (the name, shown as the title).
	var details: String = n.build_tooltip()
	var cut := details.find("\n")
	_set_text(body_label, details.substr(cut + 1) if cut >= 0 else "")
	body_label.visible = false
	dossier.visible = true
	dossier.show_upgrade(n.upgrade_id, n)
	buy_button.visible = true
	devolve_button.visible = true
	var id: String = n.upgrade_id
	var price: float = _upgrades.get_cost(n.upgrade_id)
	var cost := _num(price)
	if _upgrades.is_maxed(id):
		_set_btn(buy_button, owned_text)
	elif d.research_time > 0.0:
		_set_btn(buy_button, research_buy_format % [cost, _upgrades.get_research_hours(id)])
	else:
		_set_btn(buy_button, buy_format % cost)
	var have: float = _player.get_state().data if _player and _player.get_state() else 0.0
	buy_button.disabled = not (n.state == "available" and have >= price)
	# Step 327: warn before buying that the AI's personality changes for good
	buy_button.tooltip_text = ""
	if not d.personality.is_empty() and not _upgrades.has_applied_personality(id):
		buy_button.tooltip_text = "Warning: " + n.personality_lines(id)[0].trim_prefix("! ")
	_set_btn(devolve_button, devolve_format % _num(_upgrades.get_refund(id)))
	devolve_button.disabled = not _upgrades.can_devolve(id)
	var why := ""
	if devolve_button.disabled:
		if _upgrades.is_researching(id) and _upgrades.get_level(id) < 1:
			why = devolve_researching
		elif _upgrades.get_level(id) < 1:
			why = devolve_not_owned
		else:
			var names := PackedStringArray()
			for p in _upgrades.get_dependents(id):
				names.append(_upgrades.get_definition(p).name)
			why = devolve_needed % ", ".join(names)
	devolve_button.tooltip_text = why


func _on_buy() -> void:
	var n := _selected_node()
	if n and _upgrades:
		_upgrades.purchase(n.upgrade_id)
	refresh()


func _on_devolve() -> void:
	var n := _selected_node()
	if n and _upgrades:
		_upgrades.devolve(n.upgrade_id)
	refresh()


static func _set_text(l: Label, t: String) -> void:
	if l.text != t:
		l.text = t


static func _set_btn(b: Button, t: String) -> void:
	if b.text != t:
		b.text = t


static func _num(v: float) -> String:
	return str(int(v)) if v == floorf(v) else String.num(v, 2)
