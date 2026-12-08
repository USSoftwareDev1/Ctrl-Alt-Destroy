extends OptionButton
## Systems screen: chooses which ability the Activate button uses.
##
## UI only. Lists every ability in data/abilities/abilities.json, in file
## order, as "T<tier>  <name>"; picking one points the Activate button at it.
## Rebuilt whenever the ability data is (re)loaded, so new abilities appear
## automatically. Hover an entry for its target scope.

## The Activate button (AbilityButton) to point at the chosen ability.
@export var button: Control

var _abilities: Node


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	_abilities = get_node_or_null(^"/root/Abilities")
	if _abilities == null or button == null:
		disabled = true
		push_warning("AbilitySelector: missing Abilities or button")
		return
	item_selected.connect(_on_selected)
	_abilities.abilities_loaded.connect(func(_n): rebuild())
	rebuild()


## Re-lists the abilities, keeping the button's current ability selected.
func rebuild() -> void:
	clear()
	var ids: PackedStringArray = _abilities.get_ids()
	for i in ids.size():
		var d = _abilities.get_definition(ids[i])
		add_item("T%d  %s" % [d.tier, d.name], i)
		set_item_metadata(i, ids[i])
		set_item_tooltip(i, d.get_target_description())
	var at := Array(ids).find(button.ability_id)
	if at >= 0:
		select(at)
	elif not ids.is_empty():
		select(0)
		_on_selected(0)


## The ability ids listed, in order.
func get_listed_ids() -> Array:
	var out := []
	for i in item_count:
		out.append(get_item_metadata(i))
	return out


## Points the Activate button at one ability (by id); false if unknown.
func choose(id: String) -> bool:
	var at := get_listed_ids().find(id)
	if at < 0:
		return false
	select(at)
	_on_selected(at)
	return true


func _on_selected(index: int) -> void:
	button.ability_id = String(get_item_metadata(index))
	if button.has_method("refresh"):
		button.refresh()
