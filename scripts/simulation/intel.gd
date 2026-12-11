extends Node
## Intelligence notifications: short reports about events in the simulated
## world, stamped with the simulation time.
##
## Registered as the autoload "Intel". Pure simulation code, no interface: it
## keeps the list of notifications and announces each new one with
## notification_added; the terminal panel displays them.
##
## Influence milestones: the first time a country's AI influence reaches 25,
## 50, 75 or 100 (config/intel_config.tres) in a game, a notification such as
## "Brazil has reached 25% AI influence." is added. Each milestone is reported
## once per country per game; if one change crosses several milestones, each
## is reported, lowest first. A new world (WorldState.world_reset) starts a new,
## empty feed.
##
## Notifications are created while the simulation processes a change (inside
## the hourly tick), so they come out in the same order at every speed.
##
## Each notification is a Dictionary:
##   total_hours, day, hour  simulation time it happened
##   kind                    "influence_milestone", "world_meter" (a world
##                           meter reached a threshold: narrative report),
##                           "world_event" (a world event began), or any kind
##                           given to post()
##   country_id, milestone   which country and which level
##   text                    the readable message

## Phase 20: the fields a saved game stores (see SaveManager).
const SAVE_FIELDS := ["_notifications", "_reached"]

const CONFIG_PATH := "res://config/intel_config.tres"
const INFO_PATH := "res://data/world/country_info.json"

## Emitted for every new notification.
signal notification_added(notification: Dictionary)
## Emitted when the feed is cleared for a new world.
signal intel_reset()

var _config: Resource
var _notifications: Array[Dictionary] = []
var _reached := {}   # "country_id|milestone" -> true
var _names := {}     # country id -> display name
var _clock: Node
var _world: Node


func _ready() -> void:
	_config = load_config()
	_names = load_country_names(INFO_PATH)
	_clock = get_node_or_null(^"/root/SimClock")
	_world = get_node_or_null(^"/root/WorldState")
	if _world == null:
		push_error("Intel: WorldState not found; no influence notifications")
		return
	_world.country_changed.connect(_on_country_changed)
	_world.world_reset.connect(reset)
	_world.meter_threshold_crossed.connect(_on_meter_threshold)
	reset()


## The editable settings, or defaults if the file is missing.
static func load_config() -> Resource:
	if ResourceLoader.exists(CONFIG_PATH):
		return load(CONFIG_PATH)
	push_error("Intel: cannot open %s; using defaults" % CONFIG_PATH)
	return load("res://scripts/simulation/intel_config.gd").new()


## Country display names from the country info file ({id: name}).
static func load_country_names(path: String) -> Dictionary:
	var out := {}
	if not FileAccess.file_exists(path):
		return out
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) == TYPE_DICTIONARY and typeof(parsed.get("countries")) == TYPE_ARRAY:
		for c in parsed.countries:
			out[String(c.get("id", ""))] = String(c.get("name", c.get("id", "")))
	return out


## Clears the feed and the record of reached milestones (a new world).
## Countries that already have influence count as having reached the
## milestones at or below their current level, so they aren't reported.
func reset() -> void:
	_notifications.clear()
	_reached.clear()
	if _world:
		for id in _world.get_country_ids():
			var v: float = _world.get_country(id).ai_influence
			for m in _milestones():
				if v >= m:
					_reached["%s|%s" % [id, m]] = true
	intel_reset.emit()


## All notifications, oldest first (copies).
func get_notifications() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for n in _notifications:
		out.append(n.duplicate())
	return out


## Number of notifications kept.
func get_count() -> int:
	return _notifications.size()


## Display name of a map country (its id if unknown).
func country_name(id: String) -> String:
	return _names.get(id, id)


func _milestones() -> Array:
	var ms := Array(_config.influence_milestones)
	ms.sort()
	return ms


func _on_country_changed(id: String, attribute: StringName, value: float) -> void:
	if attribute != &"ai_influence":
		return
	for m in _milestones():
		var key := "%s|%s" % [id, m]
		if value >= m and not _reached.has(key):
			_reached[key] = true
			_add({
				"kind": "influence_milestone",
				"country_id": id,
				"milestone": m,
				"text": _config.influence_message % [country_name(id), int(m)],
			})


## Adds a notification from another system (e.g. a world event starting).
## `extra` keys are copied into it.
func post(kind: String, text: String, extra: Dictionary = {}) -> void:
	var n := extra.duplicate()
	n["kind"] = kind
	n["text"] = text
	_add(n)


func _on_meter_threshold(meter_id: String, at: float, text: String, _event: String) -> void:
	if text != "":
		post("world_meter", text, {"meter_id": meter_id, "at": at})


func _add(n: Dictionary) -> void:
	n["total_hours"] = _clock.get_total_hours() if _clock else 0
	n["day"] = _clock.day if _clock else 1
	n["hour"] = _clock.hour if _clock else 0
	_notifications.append(n)
	if _config.max_notifications > 0 and _notifications.size() > _config.max_notifications:
		_notifications = _notifications.slice(_notifications.size() - _config.max_notifications)
	if _config.print_notifications:
		print("Intel: Day %d, Hour %02d  %s" % [n.day, n.hour, n.text])
	notification_added.emit(n.duplicate())
