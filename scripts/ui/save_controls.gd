extends HBoxContainer
## In-game save controls (Phase 20), UI only: a manual Save button (Step 392),
## the autosave interval (Step 395) and a short confirmation after a save.

var save_button: Button
var autosave_select: OptionButton
var status_label: Label

var _sm: Node
var _fade := 0.0


func _ready() -> void:
	add_theme_constant_override(&"separation", 8)
	alignment = BoxContainer.ALIGNMENT_END
	_sm = get_node_or_null(^"/root/SaveManager")
	status_label = Label.new()
	status_label.name = "SaveStatus"
	status_label.theme_type_variation = &"AttributeName"
	add_child(status_label)
	autosave_select = OptionButton.new()
	autosave_select.name = "AutosaveSelect"
	autosave_select.focus_mode = Control.FOCUS_NONE
	autosave_select.tooltip_text = "Autosave interval (simulated time). Three autosave slots rotate."
	add_child(autosave_select)
	save_button = Button.new()
	save_button.name = "SaveButton"
	save_button.text = "Save"
	save_button.focus_mode = Control.FOCUS_NONE
	save_button.custom_minimum_size.x = 80
	save_button.tooltip_text = "Save the game now"
	save_button.pressed.connect(save_now)
	add_child(save_button)
	if _sm == null:
		save_button.disabled = true
		autosave_select.disabled = true
		return
	for h in _sm.AUTOSAVE_OPTIONS:
		autosave_select.add_item("Autosave: " + interval_text(h))
		autosave_select.set_item_metadata(autosave_select.item_count - 1, h)
	var at: int = _sm.AUTOSAVE_OPTIONS.find(_sm.autosave_hours)
	autosave_select.select(at if at >= 0 else 0)
	autosave_select.item_selected.connect(func(i): _sm.set_autosave_hours(int(autosave_select.get_item_metadata(i))))
	_sm.game_saved.connect(_on_saved)
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): refresh())
	var pl := get_node_or_null(^"/root/Player")
	if pl:
		pl.starting_country_chosen.connect(func(_c): refresh())
	refresh()


static func interval_text(h: int) -> String:
	if h <= 0:
		return "off"
	if h % 24 == 0:
		return "%d day%s" % [h / 24, "" if h == 24 else "s"]
	return "%d h" % h


func refresh() -> void:
	save_button.disabled = not _sm.can_save()


func save_now() -> String:
	return _sm.save_manual() if _sm and _sm.can_save() else ""


func _on_saved(path: String, kind: String) -> void:
	status_label.text = ("Autosaved" if kind == "autosave" else "Saved") + " ✓"
	status_label.tooltip_text = path.get_file()
	_fade = 4.0


func _process(delta: float) -> void:
	if _fade > 0.0:
		_fade -= delta
		if _fade <= 0.0:
			status_label.text = ""
