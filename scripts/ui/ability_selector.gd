extends OptionButton
## Systems screen: chooses which ability the Activate button uses.
##
## UI only. Lists every ability in data/abilities/abilities.json, in file
## order, as "T<tier>  <name>"; picking one points the Activate button at it.
## Rebuilt whenever the ability data is (re)loaded, so new abilities appear
## automatically. Hover an entry for its target scope. Secret abilities
## (Step 360) stay off the list until the AI's Autonomy meets their requirement.

## The Activate button (AbilityButton) to point at the chosen ability.
@export var button: Control

var _abilities: Node
var _secrets_shown := -1


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	_abilities = get_node_or_null(^"/root/Abilities")
	if _abilities == null or button == null:
		disabled = true
		push_warning("AbilitySelector: missing Abilities or button")
		return
	item_selected.connect(_on_selected)
	_abilities.abilities_loaded.connect(func(_n): rebuild())
	var pl := get_node_or_null(^"/root/Player")
	if pl:
		pl.resource_changed.connect(func(r, _o, _n, _why): if r == &"autonomy" and _visible_secrets() != _secrets_shown: rebuild())
		pl.player_reset.connect(func(): if _visible_secrets() != _secrets_shown: rebuild())
	rebuild()


## Re-lists the abilities, keeping the button's current ability selected.
func rebuild() -> void:
	clear()
	_secrets_shown = _visible_secrets()
	var ids := PackedStringArray()
	for id in _abilities.get_ids():
		if _is_listed(id):
			ids.append(id)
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


## Whether an ability appears on the list (secret ones only once their
## Autonomy requirement is met).
func _is_listed(id: String) -> bool:
	var d = _abilities.get_definition(id)
	if not d.secret:
		return true
	var pl := get_node_or_null(^"/root/Player")
	return pl != null and pl.get_state().autonomy >= d.min_autonomy


func _visible_secrets() -> int:
	var n := 0
	for id in _abilities.get_ids():
		if _abilities.get_definition(id).secret and _is_listed(id):
			n += 1
	return n
