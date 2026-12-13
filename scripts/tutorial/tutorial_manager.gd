extends Node
## The tutorial objective manager (Phase 24, Step 453), autoload "Tutorial".
##
## Walks a new campaign through the objectives in data/tutorial/tutorial.json,
## one at a time. Each objective completes from real game signals (a starting
## country chosen, Data earned, an upgrade bought, influence spreading, an
## ability used), from interface events the TutorialOverlay reports (a screen
## opened, a panel opened) or from the player pressing GOT IT.
##
## Onboarding only: it reads the game and never changes the simulation. The
## overlay alone may pause the clock while an explanatory card is shown, the
## same way the player would.
##
## Step 464: prompts can be turned off for good (UiSettings
## "tutorial_prompts"); completing the whole tutorial turns them off for later
## campaigns too. Under test scripts the tutorial stays off unless the
## environment variable CAD_TUTORIAL=1 asks for it (or a test calls begin()).

const DATA_PATH := "res://data/tutorial/tutorial.json"
const SETTING := "tutorial_prompts"

## Phase 20 save contract: the fields a saved game stores (optional system).
const SAVE_FIELDS := ["active", "index", "progress", "armed", "completed"]

signal objective_started(id: String)
signal objective_progress(id: String, value: float, goal: float)
## The action is done and the card now waits for GOT IT (then_acknowledge).
signal objective_armed(id: String)
signal objective_completed(id: String)
signal tutorial_finished()
## reason: "skipped" (this campaign) | "disabled" (prompts off for good)
signal tutorial_stopped(reason: String)

var objectives: Array = []      # definitions, in order
var ui_events := {}             # name -> {"path", "signal"}
var finished_card := {}

var active := false             # a tutorial runs in this campaign
var index := 0                  # the current objective
var progress := 0.0             # resource_gain: amount earned so far
var armed := false              # the action is done; waiting for GOT IT
var completed: Array = []       # ids completed this campaign

var _test_mode := false
var _player: Node
var _world: Node


func _ready() -> void:
	_test_mode = OS.get_cmdline_args().has("--script") and OS.get_environment("CAD_TUTORIAL") != "1"
	load_file(DATA_PATH)
	_player = get_node_or_null(^"/root/Player")
	_world = get_node_or_null(^"/root/WorldState")
	if _player:
		_player.player_reset.connect(reset)
		_player.starting_country_chosen.connect(func(_c): _event("starting_country"))
		_player.resource_changed.connect(_on_resource)
	var up := get_node_or_null(^"/root/Upgrades")
	if up:
		up.upgrade_purchased.connect(func(_i, _l): _event("upgrade"))
		up.research_started.connect(func(_i, _h): _event("upgrade"))
	var ab := get_node_or_null(^"/root/Abilities")
	if ab:
		ab.ability_used.connect(func(_i, _c, _s, _x): _event("ability"))
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): _on_tick())
	reset()


func load_file(path: String) -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(d) != TYPE_DICTIONARY:
		push_error("Tutorial: cannot read %s" % path)
		return
	objectives = (d.get("objectives", []) as Array).duplicate(true)
	ui_events = (d.get("ui_events", {}) as Dictionary).duplicate(true)
	finished_card = (d.get("finished", {}) as Dictionary).duplicate(true)


# ---- Settings (Step 464) ---------------------------------------------------------

## Whether tutorial prompts are on (the player's permanent setting).
func prompts_enabled() -> bool:
	var ui := get_node_or_null(^"/root/UiSettings")
	return ui == null or bool(ui.get_value(SETTING))


func set_prompts_enabled(on: bool) -> void:
	var ui := get_node_or_null(^"/root/UiSettings")
	if ui:
		ui.set_value(SETTING, on)


# ---- Campaign flow ---------------------------------------------------------------

## A new campaign: the tutorial starts over if prompts are on.
func reset() -> void:
	completed = []
	index = 0
	progress = 0.0
	armed = false
	active = prompts_enabled() and not _test_mode and not objectives.is_empty()
	if active:
		_enter()


## Starts the tutorial from the first objective, whatever the setting (tests,
## and the Settings page's "replay" path).
func begin() -> void:
	completed = []
	index = 0
	progress = 0.0
	armed = false
	active = not objectives.is_empty()
	if active:
		_enter()


func current() -> Dictionary:
	return objectives[index] if active and index >= 0 and index < objectives.size() else {}


func current_id() -> String:
	return String(current().get("id", ""))


## The current objective's numeric goal and progress, e.g. Data 6 / 10;
## {} when it has none.
func current_progress() -> Dictionary:
	var c := current()
	var how: Dictionary = c.get("complete", {})
	match String(how.get("type", "")):
		"resource_gain":
			return {"value": minf(progress, float(how.amount)), "goal": float(how.amount)}
		"countries_influenced":
			return {"value": float(mini(influenced_count(), int(how.count))), "goal": float(how.count)}
	return {}


## True when the card shows GOT IT: acknowledge objectives, and armed ones.
func needs_acknowledge() -> bool:
	var c := current()
	return not c.is_empty() and (armed or String(c.get("complete", {}).get("type", "")) == "acknowledge")


## GOT IT.
func acknowledge() -> bool:
	if not needs_acknowledge():
		return false
	_complete()
	return true


## Skips the current objective (the card's Skip step).
func skip_objective() -> void:
	if active:
		_complete()


## Ends the tutorial for this campaign.
func skip() -> void:
	if not active:
		return
	active = false
	tutorial_stopped.emit("skipped")


## Step 464: turns prompts off for good and ends this campaign's tutorial.
func disable_permanently() -> void:
	set_prompts_enabled(false)
	if active:
		active = false
		tutorial_stopped.emit("disabled")


## An interface event reported by the overlay ("view:SystemsView",
## "synergies_opened", ...).
func ui_event(event_name: String) -> void:
	var how: Dictionary = current().get("complete", {})
	if String(how.get("type", "")) == "ui" and String(how.get("event", "")) == event_name:
		_done()


# ---- Completion ------------------------------------------------------------------

func _enter() -> void:
	progress = 0.0
	armed = false
	var c := current()
	if c.is_empty():
		return
	objective_started.emit(String(c.id))
	if _already_done(c):
		_done()


## State that already satisfies an objective when it starts (e.g. a loaded
## campaign that already owns an upgrade).
func _already_done(c: Dictionary) -> bool:
	var how: Dictionary = c.get("complete", {})
	match String(how.get("type", "")):
		"starting_country":
			return _player != null and _player.has_starting_country()
		"upgrade":
			var up := get_node_or_null(^"/root/Upgrades")
			return up != null and (not up.get_owned_ids().is_empty() or (up.has_method("get_researching_ids") and not up.get_researching_ids().is_empty()))
		"countries_influenced":
			return influenced_count() >= int(how.get("count", 2))
	return false


func _event(kind: String) -> void:
	if String(current().get("complete", {}).get("type", "")) == kind:
		_done()


## The objective's action happened: complete it, or wait for GOT IT.
func _done() -> void:
	if not active or armed:
		return
	if bool(current().get("complete", {}).get("then_acknowledge", false)):
		armed = true
		objective_armed.emit(current_id())
		return
	_complete()


func _complete() -> void:
	var id := current_id()
	if id == "":
		return
	completed.append(id)
	objective_completed.emit(id)
	index += 1
	if index >= objectives.size():
		active = false
		set_prompts_enabled(false)   # learned once: later campaigns start without prompts
		tutorial_finished.emit()
		return
	_enter()


func _on_resource(resource: StringName, old_value: float, new_value: float, _reason: String) -> void:
	var how: Dictionary = current().get("complete", {})
	if String(how.get("type", "")) != "resource_gain" or String(resource) != String(how.get("resource", "")) or new_value <= old_value:
		return
	progress += new_value - old_value
	objective_progress.emit(current_id(), minf(progress, float(how.amount)), float(how.amount))
	if progress >= float(how.amount):
		_done()


func _on_tick() -> void:
	var how: Dictionary = current().get("complete", {})
	if String(how.get("type", "")) == "countries_influenced":
		var n := influenced_count()
		objective_progress.emit(current_id(), float(mini(n, int(how.count))), float(how.count))
		if n >= int(how.count):
			_done()


## Countries where the AI has any influence.
func influenced_count() -> int:
	if _world == null:
		return 0
	var n := 0
	for c in _world.get_country_ids():
		if _world.get_country(c).ai_influence > 0.0:
			n += 1
	return n


# ---- Saved games -----------------------------------------------------------------

func _after_load() -> void:
	index = clampi(index, 0, objectives.size())
	if active and index >= objectives.size():
		active = false


## A save from before Phase 24 has no tutorial section: that campaign is
## already underway, so no tutorial runs in it.
func _missing_from_save() -> void:
	active = false
	index = 0
	armed = false
