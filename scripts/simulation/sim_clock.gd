extends Node
## Simulation clock: tracks the in-game day and hour.
##
## Pure simulation logic with no interface code. Registered as the autoload
## "SimClock" so any system can read it. Starting values, day length and
## speed come from config/sim_clock_config.tres.
##
## The clock advances by itself: one simulation hour passes every
## real_seconds_per_hour real seconds (1 second by default), multiplied by the
## current speed (1x, 2x, 4x...). While paused it stays frozen, keeping any
## part-hour already built up for when it resumes.
##
## sim_tick is the central heartbeat of the simulation: it fires exactly once
## for every simulated hour that passes, in order, even when several hours pass
## in one frame (high speed or a slow frame). Simulation systems should connect
## to sim_tick to do their hourly work.
##
## sim_day_tick is the daily heartbeat: it fires exactly once each time a new
## simulated day begins (at the rollover to Hour 00), right after that hour's
## sim_tick. Systems with daily work should connect to it.
##
## RULES FOR ALL SIMULATION CODE (frame-rate independence):
## - Do game calculations only in sim_tick / sim_day_tick handlers, in whole
##   simulated hours. Never use frame delta, _process or _physics_process
##   timing for anything that affects game results.
## - Frame rate and speed (1x/2x/4x) only change WHEN ticks arrive in real
##   time, never what happens in them: N simulated hours always produce the
##   same results at any speed or frame rate.
## - Pausing stops every tick, including the rest of a batch if a tick
##   handler pauses mid-frame; the unfinished hours wait until resume.

## Phase 20: the fields a saved game stores (see SaveManager).
const SAVE_FIELDS := ["day", "hour", "speed", "ticks_since_start", "_holds"]

const CONFIG_PATH := "res://config/sim_clock_config.tres"
const CONFIG_CACHE := preload("res://scripts/simulation/config_cache.gd")

## Central simulation tick: emitted once for every simulated hour that passes,
## after the clock has moved to that hour. total_hours counts hours since
## Day 1, Hour 00. Never emitted while paused or on reset.
signal sim_tick(day: int, hour: int, total_hours: int)
## Daily simulation tick: emitted once each time a new simulated day begins,
## after the sim_tick for that day's Hour 00. day is the day just started.
## Not emitted for the starting day, while paused, or on reset.
signal sim_day_tick(day: int)
## Emitted whenever the day or hour changes (including on reset). Unlike
## sim_tick, it fires once per change, even if several hours passed at once.
signal time_changed(day: int, hour: int)
## Emitted when the clock is paused or resumed.
signal paused_changed(paused: bool)
## Emitted when the speed multiplier changes.
signal speed_changed(speed: float)

## True while the clock is frozen. Change it with set_paused().
var paused: bool = false

## Current simulated day (starts at 1).
var day: int = 1
## Current simulated hour within the day (0 to hours_per_day - 1).
var hour: int = 0
## Hours in one simulated day.
var hours_per_day: int = 24
## Real seconds per simulation hour.
var real_seconds_per_hour: float = 1.0
## Whether each new hour is printed to the Output panel.
var print_each_hour: bool = false
## Current speed multiplier (1 = one hour per real_seconds_per_hour). Change it with set_speed().
var speed: float = 1.0
## Speeds offered to the player, from the config.
var speed_options: PackedFloat32Array = PackedFloat32Array([1.0, 2.0, 4.0])
## Number of sim_tick signals emitted since the game started. Not cleared by reset().
var ticks_since_start: int = 0

## Real time collected towards the next simulation hour.
var _elapsed: float = 0.0


func _ready() -> void:
	CONFIG_CACHE.hold_all()   # every config stays loaded: fast reads, lab edits persist
	reset()
	print("SimClock started at ", get_time_label())


func _process(delta: float) -> void:
	tick(delta)


## Loads the config and sets the clock back to its starting day and hour (a new
## game). The clock starts paused if the config's start_paused is on.
func reset() -> void:
	var config: Resource = load(CONFIG_PATH)
	hours_per_day = maxi(1, config.hours_per_day)
	day = maxi(1, config.start_day)
	hour = clampi(config.start_hour, 0, hours_per_day - 1)
	real_seconds_per_hour = maxf(0.01, config.real_seconds_per_hour)
	print_each_hour = config.print_each_hour
	speed_options = config.speed_options
	speed = maxf(0.01, config.start_speed)
	_elapsed = 0.0
	time_changed.emit(day, hour)
	speed_changed.emit(speed)
	# A new game starts paused (start_paused in the config) so the player can
	# choose a starting country before any time passes.
	set_paused(config.start_paused)


## Feeds real elapsed time (in seconds) into the clock, advancing one hour for
## every real_seconds_per_hour collected, sped up by the current speed. Leftover
## time carries over, so no time is lost between frames. Returns the number of
## hours that passed.
func tick(real_seconds: float) -> int:
	if paused or real_seconds <= 0.0:
		return 0
	_elapsed += real_seconds * speed
	var hours := int(floor(_elapsed / real_seconds_per_hour))
	if hours <= 0:
		return 0
	_elapsed -= hours * real_seconds_per_hour
	var done := advance_hours(hours)
	if done < hours:
		# A tick handler paused the clock mid-batch: keep the unfinished hours
		# so they tick after resume, exactly as they would have at 1x.
		_elapsed += (hours - done) * real_seconds_per_hour
	return done


## Freezes (true) or resumes (false) the clock. Does nothing if already in that state.
## Holds (Step 300): while any hold is active the clock stays paused and
## set_paused(false) is refused (e.g. a mandatory event decision is waiting).
var _holds := {}


## Adds or removes a named hold. Adding one pauses the clock at once.
func set_hold(reason: String, on: bool) -> void:
	if on:
		_holds[reason] = true
		set_paused(true)
	else:
		_holds.erase(reason)


func is_held() -> bool:
	return not _holds.is_empty()


func set_paused(value: bool) -> void:
	if not value and is_held():
		return   # a mandatory decision is waiting: time can't run
	if value == paused:
		return
	paused = value
	if print_each_hour:
		print("SimClock ", "paused at " if paused else "resumed at ", get_time_label())
	paused_changed.emit(paused)


## Sets the speed multiplier (for example 1, 2 or 4). Values of zero or below are ignored.
func set_speed(value: float) -> void:
	if value <= 0.0 or is_equal_approx(value, speed):
		return
	speed = value
	if print_each_hour:
		print("SimClock speed ", get_speed_label())
	speed_changed.emit(speed)


## Readable speed, for example "2×".
func get_speed_label() -> String:
	return format_speed(speed)


## Formats a speed multiplier for display, for example 2.0 -> "2×", 0.5 -> "0.5×".
static func format_speed(value: float) -> String:
	return ("%d×" % int(value)) if is_equal_approx(value, roundf(value)) else ("%s×" % str(snappedf(value, 0.01)))


## Switches between paused and running.
func toggle_paused() -> void:
	set_paused(not paused)


## Moves the clock forward by a whole number of hours, rolling over into new days.
## Steps one hour at a time, emitting sim_tick for each hour (and sim_day_tick
## when a new day begins), then emits time_changed once. Does nothing while
## paused, and stops early if a tick handler pauses the clock. Negative values
## are ignored. Returns the number of hours actually advanced.
func advance_hours(hours: int) -> int:
	var done := 0
	for i in maxi(hours, 0):
		if paused:
			break
		done += 1
		var new_day := false
		hour += 1
		if hour >= hours_per_day:
			hour = 0
			day += 1
			new_day = true
		if print_each_hour:
			print("SimClock tick: ", get_time_label())
		ticks_since_start += 1
		_ticking = true
		sim_tick.emit(day, hour, get_total_hours())
		_ticking = false
		if new_day:
			if print_each_hour:
				print("SimClock new day: Day ", day)
			sim_day_tick.emit(day)
	if done > 0:
		time_changed.emit(day, hour)
	return done


## Total hours elapsed since Day 1, Hour 00.
var _ticking := false


## True while sim_tick is being emitted (listeners connected later still
## have this hour to process), e.g. so a timed effect placed during a tick can
## last its full duration (Step 330).
func is_ticking() -> bool:
	return _ticking


func get_total_hours() -> int:
	return (day - 1) * hours_per_day + hour


## Readable time, for example "Day 1, Hour 00".
func get_time_label() -> String:
	return "Day %d, Hour %02d" % [day, hour]


## Phase 20: after a saved game is loaded: paused, and the display updated.
func _after_load() -> void:
	_elapsed = 0.0
	paused = true
	paused_changed.emit(true)
	time_changed.emit(day, hour)
	speed_changed.emit(speed)
