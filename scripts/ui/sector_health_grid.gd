extends GridContainer
## The Systems screen's sector health bars: one bar (sector_health_bar.gd) per
## sector in data/world/sectors.json, in file order, laid out in `columns`
## columns. Built from the sector list when the screen loads, so adding a
## sector to the data file adds its bar automatically.
##
## Display only: each bar reads WorldState and never changes it. Bars are
## named "<SectorName>Health" (e.g. "PowerHealth", "WaterHealth").

const SECTOR_HEALTH_BAR := preload("res://scripts/ui/sector_health_bar.gd")

## The world map whose selected country the bars show (WorldMap node).
@export var map: Control
## Space between bars.
@export var h_gap: int = 32
@export var v_gap: int = 24


func _ready() -> void:
	add_theme_constant_override(&"h_separation", h_gap)
	add_theme_constant_override(&"v_separation", v_gap)
	var world := get_node_or_null(^"/root/WorldState")
	if world == null:
		push_warning("SectorHealthGrid: WorldState not found")
		return
	for sector in world.get_sector_list():
		var bar = SECTOR_HEALTH_BAR.new()
		bar.name = "%sHealth" % String(sector.name).replace(" ", "")
		bar.map = map
		bar.sector_id = sector.id
		bar.mouse_filter = Control.MOUSE_FILTER_PASS
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(bar)


## The bar of one sector (null if none).
func get_bar(sector_id: StringName) -> Control:
	for c in get_children():
		if c.sector_id == sector_id:
			return c
	return null
