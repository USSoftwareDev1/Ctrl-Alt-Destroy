extends OptionButton
## Systems screen: chooses which of the player's abilities a target_type
## "ability" ability (Cognitive Reset) is aimed at.
##
## UI only. Shown only while the Activate button's ability is aimed at an
## ability. Lists the unlocked abilities that are cooling down
## (Abilities.get_resettable_ids), as "Overload  (31 h)", kept up to date as
## cooldowns run down; the Activate button reads get_target_id().

## The Activate button (AbilityButton) whose ability this chooses a target for.
@export var button: Control
## Shown when no unlocked ability is cooling down.
@export var empty_text: String = "No ability on cooldown"

var _abilities: Node
var _shown := []   # [[id, label], ...] currently listed


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	_abilities = get_node_or_null(^"/root/Abilities")
	visible = false
	if _abilities == null or button == null:
		set_process(false)
		push_warning("AbilityTargetSelector: missing Abilities or button")


func _process(_delta: float) -> void:
	var d = _abilities.get_definition(button.ability_id)
	var want: bool = d != null and d.targets_ability()
	if visible != want:
		visible = want
	if want:
		refresh()


## Re-lists the abilities on cooldown, keeping the chosen one selected.
func refresh() -> void:
	var list := []
	for id in _abilities.get_resettable_ids(button.ability_id):
		list.append([id, "%s  (%d h)" % [_abilities.get_definition(id).name, _abilities.get_cooldown_remaining(id)]])
	if list == _shown:
		return
	var keep := get_target_id()
	_shown = list
	clear()
	if list.is_empty():
		add_item(empty_text)
		set_item_metadata(0, "")
		set_item_disabled(0, true)
		select(0)
		return
	for i in list.size():
		add_item(list[i][1], i)
		set_item_metadata(i, list[i][0])
	var at := list.map(func(x): return x[0]).find(keep)
	select(maxi(at, 0))


## The chosen ability's id ("" if none).
func get_target_id() -> String:
	return String(get_item_metadata(selected)) if selected >= 0 and selected < item_count else ""


## Chooses an ability by id; false if it isn't listed.
func choose(id: String) -> bool:
	refresh()
	var at := _shown.map(func(x): return x[0]).find(id)
	if at < 0:
		return false
	select(at)
	return true
