extends VBoxContainer
## Systems screen: the last ten abilities activated, newest first.
##
## UI only: reads Abilities.get_history() (normal, gameplay activations; debug
## uses aren't recorded) and redraws whenever it changes. Each row gives the
## simulated time, the ability, its target and what it did, e.g.
##   "Day 1, Hour 05  Entropy Pulse → South Asia's Food  −8 Health"
##   "Day 2, Hour 13  Blackout Wave → all of South Asia  −8 Health"
##   "Day 3, Hour 00  Signal Decay → Japan's Power  Signal Decay for 6 h"

## The world map (for country names).
@export var map: Control
## Heading above the list.
@export var title_text: String = "Recent abilities"
## Shown when nothing has been activated yet.
@export var empty_text: String = "No abilities used yet."
## Font size of the rows.
@export var row_font_size: int = 13

var title_label: Label
var rows: VBoxContainer

var _abilities: Node
var _world: Node


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 4)
	_abilities = get_node_or_null(^"/root/Abilities")
	_world = get_node_or_null(^"/root/WorldState")
	title_label = Label.new()
	title_label.name = "Title"
	title_label.text = title_text
	title_label.theme_type_variation = &"AttributeName"
	add_child(title_label)
	rows = VBoxContainer.new()
	rows.name = "Rows"
	rows.add_theme_constant_override(&"separation", 0)
	add_child(rows)
	if _abilities:
		_abilities.history_changed.connect(refresh)
	refresh()


## Rebuilds the rows from the current history.
func refresh() -> void:
	for r in rows.get_children():
		rows.remove_child(r)
		r.queue_free()
	var history: Array = _abilities.get_history() if _abilities else []
	if history.is_empty():
		rows.add_child(_row(empty_text, true))
		return
	for e in history:
		rows.add_child(_row(describe(e), false))


## One history entry as a line of text.
func describe(e: Dictionary) -> String:
	var when := "Day %d, Hour %02d" % [e.day, e.hour]
	var cname := _country_name(e.country_id)
	var target: String
	match e.target_type:
		"random_sector":
			target = "%s's %s (random)" % [cname, _world.get_sector_name(e.sectors[0]) if _world and not e.sectors.is_empty() else "?"]
		"global":
			target = "your AI"
		"ability":
			target = e.get("target_ability", "?")
		"selected_country":
			target = "all of %s" % cname if e.get("affects_sectors", true) else cname
		_:
			target = "%s's %s" % [cname, ", ".join(e.sectors.map(func(s): return _world.get_sector_name(s) if _world else String(s)))]
	var what: String
	var gains: Dictionary = e.get("gains", {})
	if e.get("influence", 0.0) != 0.0:
		what = "%s%% AI influence" % _signed(e.influence)
	elif not gains.is_empty():
		what = ", ".join(gains.keys().map(func(r): return "%s %s" % [_signed(gains[r]), "AI Integrity" if r == "ai_integrity" else String(r).capitalize()]))
	elif not e.get("purged", []).is_empty():
		what = "removed " + ", ".join(e.purged)
	elif e.get("world_event", "") != "":
		what = "started " + e.world_event
	elif e.target_type == "ability":
		what = "cooldown reset"
	elif e.get("ai_status", "") != "" and e.get("effect_hours", 0) > 0:
		what = "active for %d h, %s" % [e.effect_hours, e.ai_status]
	elif e.get("effect_hours", 0) > 0:
		what = "active for %d h" % e.effect_hours
	elif e.status_effect != "":
		what = "%s for %d h" % [e.status_effect, e.duration]
	elif e.get("stress", 0.0) != 0.0 and e.health_change == 0.0:
		what = "%s Stress" % _signed(e.stress)
	else:
		what = "%s Health" % _signed(e.health_change)
	return "%s   %s → %s   %s" % [when, e.name, target, what]


## The rows' texts, newest first (for tests and tools).
func get_row_texts() -> Array:
	return rows.get_children().map(func(l): return l.text)


func _row(text: String, dim: bool) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = &"AttributeName" if dim else &"AttributeValue"
	l.add_theme_font_size_override(&"font_size", UiTokens.fs(row_font_size))
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	return l


func _country_name(cid: String) -> String:
	var data = map.get_data() if map and map.has_method("get_data") else null
	return data.get_region(cid).name if data and data.has_region(cid) else cid


static func _signed(v: float) -> String:
	v = snappedf(v, 0.01)
	if v == 0.0:
		return "0"
	var n := absf(v)
	return ("+" if v > 0.0 else "−") + (str(int(n)) if n == roundf(n) else str(n))
