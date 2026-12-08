extends PanelContainer
## The message shown when a new game begins, asking the player to pick a
## starting country, and the hook that turns their pick into the start.
##
## UI only. Sits at the top centre of the World map and is visible while the
## game is waiting for a starting country (the clock starts paused; see
## start_paused in config/sim_clock_config.tres). It lets every click through,
## so the map underneath can still be clicked, zoomed and dragged.
##
## The first country selected on the map (by clicking it or through search)
## while no starting country has been chosen is passed to
## Player.choose_starting_country(), which gives it its starting AI influence
## and starts the simulation. The message then hides; it comes back if the
## player state is reset for a new game.

## The world map whose selection picks the starting country (WorldMap node).
@export var map: Control
## Headline.
@export var title_text: String = "SELECT A STARTING COUNTRY"
## Line under the headline.
@export var body_text: String = "Click a country on the map to establish your first foothold."

var _player: Node


func _ready() -> void:
	theme_type_variation = &"PromptPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 4)
	add_child(box)
	var title := Label.new()
	title.name = "Title"
	title.text = title_text
	title.theme_type_variation = &"PromptTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(title)
	var body := Label.new()
	body.name = "Body"
	body.text = body_text
	body.theme_type_variation = &"PromptText"
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(body)
	_player = get_node_or_null(^"/root/Player")
	if _player == null:
		push_warning("StartPrompt: Player autoload not found")
		return
	_player.starting_country_chosen.connect(func(_id): _refresh())
	_player.player_reset.connect(_refresh)
	if map:
		map.region_selected.connect(_on_region_selected)
	else:
		push_warning("StartPrompt: no map assigned; can't pick a starting country")
	_refresh()


func _on_region_selected(id: String) -> void:
	if id == "" or _player.has_starting_country():
		return
	_player.choose_starting_country(id)


func _refresh() -> void:
	visible = not _player.has_starting_country()
