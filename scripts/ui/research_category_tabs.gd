extends TabBar
## Category tabs above the AI Lab research tree: one tab per upgrade category
## in the data, in order of first appearance. Choosing a tab shows that
## category's tree (ResearchTree.set_category); each keeps its own zoom and pan.
##
## UI only and generic: tabs come from the data (Upgrades.get_categories()), so
## giving an upgrade a new "category" in data/upgrades/upgrades.json adds a tab.
## When the data is reloaded the tabs are rebuilt, keeping the current tab if
## its category still exists (otherwise the first tab is chosen).

## The research tree this switches.
@export var tree: Control

var _upgrades: Node


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	_upgrades = get_node_or_null(^"/root/Upgrades")
	tab_changed.connect(_on_tab_changed)
	if tree and not tree.is_node_ready():
		await tree.ready
	if _upgrades:
		_upgrades.upgrades_loaded.connect(func(_n): rebuild())
	rebuild()


## Recreates one tab per category, keeping the current category if possible.
func rebuild() -> void:
	var keep: String = get_category()
	var cats: PackedStringArray = _upgrades.get_categories() if _upgrades else PackedStringArray()
	set_block_signals(true)
	clear_tabs()
	for c in cats:
		add_tab(c)
	var i := cats.find(keep)
	if cats.size() > 0:
		current_tab = maxi(i, 0)
	set_block_signals(false)
	if tree:
		tree.set_category(get_category())


## Category of the current tab ("" if there are no tabs).
func get_category() -> String:
	return get_tab_title(current_tab) if tab_count > 0 and current_tab >= 0 else ""


## Switches to the tab for this category. Returns false if there is none.
func select_category(c: String) -> bool:
	for i in tab_count:
		if get_tab_title(i) == c:
			current_tab = i
			return true
	return false


func _on_tab_changed(_i: int) -> void:
	if tree:
		tree.set_category(get_category())
