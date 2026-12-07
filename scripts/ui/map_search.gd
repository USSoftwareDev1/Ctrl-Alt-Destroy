extends VBoxContainer
## Search field for selecting a map country by name.
##
## UI only: matching is done by WorldMapData.search(). As the player types, up
## to max_results suggestions appear below the field (map country name, plus
## the real country that matched, e.g. "Central Europe — Germany").
## Click a suggestion, or use Up/Down and Enter, to select that country on the
## map. Enter with no suggestion highlighted picks the best match. Escape
## clears the field.
##
## Expects two children: a LineEdit named "Query" and an ItemList named "Results".

## The world map to search and select on (WorldMap node).
@export var map: Control
## Most suggestions shown at once.
@export_range(1, 20) var max_results: int = 8

@onready var _query: LineEdit = $Query
@onready var _list: ItemList = $Results
var _matches: Array[Dictionary] = []


func _ready() -> void:
	_list.visible = false
	_list.auto_height = true
	_list.focus_mode = Control.FOCUS_NONE
	if map == null:
		_query.editable = false
		push_warning("MapSearch: no map assigned")
		return
	_query.text_changed.connect(_on_text_changed)
	_query.text_submitted.connect(func(_t): _choose(_list.get_selected_items()[0] if _list.is_anything_selected() else 0))
	_query.gui_input.connect(_on_query_input)
	_query.focus_exited.connect(func(): _list.visible = false)
	_list.item_clicked.connect(func(index, _pos, button): if button == MOUSE_BUTTON_LEFT: _choose(index))


## Current suggestions (as returned by WorldMapData.search).
func get_matches() -> Array[Dictionary]:
	return _matches


func _on_text_changed(text: String) -> void:
	var data = map.get_data()
	_matches = data.search(text, max_results) if data else []
	_list.clear()
	for m in _matches:
		_list.add_item(m.name if m.via == "" or m.via == m.name else "%s — %s" % [m.name, m.via])
	_list.visible = not _matches.is_empty()


func _on_query_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed):
		return
	match event.keycode:
		KEY_DOWN, KEY_UP:
			if _matches.is_empty():
				return
			var i := _list.get_selected_items()[0] if _list.is_anything_selected() else -1
			i = clampi(i + (1 if event.keycode == KEY_DOWN else -1), 0, _matches.size() - 1)
			_list.select(i)
			_list.ensure_current_is_visible()
			_query.accept_event()
		KEY_ESCAPE:
			_query.clear()
			_on_text_changed("")
			_query.release_focus()
			_query.accept_event()


func _choose(index: int) -> void:
	if index < 0 or index >= _matches.size():
		return
	var m: Dictionary = _matches[index]
	map.select_region(m.id)
	_query.text = m.name
	_query.caret_column = _query.text.length()
	_matches.clear()
	_list.clear()
	_list.visible = false
	_query.release_focus()
