extends VBoxContainer
## Debug tool: one "<Sector> health −10" button (debug_sector_button.gd) per
## sector in data/world/sectors.json, in file order. Built from the sector
## list when the screen loads, so adding a sector to the data file adds its
## debug item automatically. Each acts on the country selected on the map.
##
## Placed under the DEBUG Resources panel, which lists it in its "Selected
## country" section. Buttons are named "Debug<SectorName>Button".

const DEBUG_SECTOR_BUTTON := preload("res://scripts/ui/debug_sector_button.gd")
const DEBUG_STATUS_BUTTON := preload("res://scripts/ui/debug_status_button.gd")

## The world map whose selected country the buttons act on (WorldMap node).
@export var map: Control
## Health change each button makes (negative reduces). Exact: as debug
## controls they bypass Resilience and other gameplay modifiers.
@export var amount: float = -10.0
## Space between buttons.
@export var gap: int = 6


func _ready() -> void:
	add_theme_constant_override(&"separation", gap)
	var world := get_node_or_null(^"/root/WorldState")
	if world == null:
		push_warning("DebugSectorButtons: WorldState not found")
		return
	for sector in world.get_sector_list():
		var b = DEBUG_SECTOR_BUTTON.new()
		b.name = "Debug%sButton" % String(sector.name).replace(" ", "")
		b.theme_type_variation = &"DebugButton"
		b.map = map
		b.sector_id = sector.id
		b.amount = amount
		add_child(b)
	# Step 286: one toggle per playable gameplay status (Volatile).
	var si := get_node_or_null(^"/root/StatusInteractions")
	if si:
		for sid in si.get_status_ids():
			if si.is_available(sid):
				var t = DEBUG_STATUS_BUTTON.new()
				t.name = "Debug%sStatusButton" % si.get_status_name(sid).replace(" ", "")
				t.theme_type_variation = &"DebugButton"
				t.map = map
				t.status_id = sid
				add_child(t)
