class_name PlayerState
extends RefCounted
## Simulation state of the player's stolen AI: its five primary resources.
##
## Pure simulation data, no interface code. One PlayerState lives for the
## whole game in the "Player" autoload (scripts/simulation/player.gd); its
## starting values come from config/player_config.tres.
##
## Resources (property name — gameplay purpose):
##   data          spendable research and upgrade currency
##   compute       available capacity for active AI abilities
##   energy        resource needed to sustain the AI
##   ai_integrity  operational health of the stolen intelligence (percent)
##   exposure      visibility of the player's fictional activity (percent)
##
## Initial values: every new PlayerState starts at the values in
## config/player_config.tres (Data 100, Compute 100, Energy 100,
## AI Integrity 100%, Exposure 0%). If that file is missing, the same values
## built into player_config.gd are used.
##
## Limits: no resource can ever be negative (every change is clamped at 0).
## Compute can't go above max_compute (100 at the start, start_max_compute in
## config/player_config.tres; upgrades can raise it). Data and Energy have no
## upper limit; AI Integrity and Exposure are percentages and stop at 100.
## Values outside the limits are clamped when set; an invalid number becomes 0.
## Lowering max_compute below the current Compute lowers Compute with it.
## AI Integrity is shown as a percentage but is limited by max_ai_integrity (100 at
## the start, start_max_ai_integrity; upgrades can raise it above 100) instead of
## a fixed 100; lowering the maximum lowers Integrity with it.
##
## AI characteristics (Phase 16, Step 325), each 0–100, not resources (never
## spent, not in the resource bar):
##   autonomy    how independently the AI behaves
##   volatility  likelihood of unexpected fictional effects
##   loyalty     willingness to keep following the player's commands
## Start values: start_autonomy / start_volatility / start_loyalty in
## config/player_config.tres (0, 0, 100). Read and changed like the resources
## (get_value / set_value / change_value), saved with them (to_dict). Nothing
## changes them or reads them yet: later Phase 16 steps do.

const MIN_VALUE := 0.0
## Upper limit of the percentage resources.
const MAX_PERCENT := 100.0

## The five resource property names, in a fixed order (used for saving,
## comparing and displaying).
const RESOURCES: Array[StringName] = [
	&"data",
	&"compute",
	&"energy",
	&"ai_integrity",
	&"exposure",
]

## Resources measured as a percentage (0–100).
const PERCENT_RESOURCES: Array[StringName] = [&"ai_integrity", &"exposure"]

## Resource limits (not resources themselves, but stats upgrades can change).
const LIMITS: Array[StringName] = [&"max_compute", &"max_ai_integrity"]

## The AI's characteristics (Step 325): 0–100 each, not resources.
const CHARACTERISTICS: Array[StringName] = [&"autonomy", &"volatility", &"loyalty"]

## Display name of each resource and limit.
const LABELS := {
	&"data": "Data",
	&"compute": "Compute",
	&"energy": "Energy",
	&"ai_integrity": "AI Integrity",
	&"exposure": "Exposure",
	&"max_compute": "Max Compute",
	&"max_ai_integrity": "Max Integrity",
	&"autonomy": "Autonomy",
	&"volatility": "Volatility",
	&"loyalty": "Loyalty",
}

## Reason recorded for a change made without one (e.g. setting a property
## directly).
const DEFAULT_REASON := "Unspecified"

## Called after any resource actually changes value, however it was changed:
## on_change.call(resource: StringName, old_value: float, new_value: float, reason: String).
## Not set by default; the Player global uses it to keep the resource history.
var on_change: Callable

var _reason := ""

## Highest value Compute can have (0 or more).
## Highest value AI Integrity can have (100 at the start; upgrades can raise it).
var max_ai_integrity: float = INF:
	set(v):
		var old := max_ai_integrity
		max_ai_integrity = _clamp(v, false)
		_report(&"max_ai_integrity", old, max_ai_integrity)
		if ai_integrity > max_ai_integrity:
			ai_integrity = max_ai_integrity
var max_compute: float = INF:
	set(v):
		var old := max_compute
		max_compute = _clamp(v, false)
		_report(&"max_compute", old, max_compute)
		if compute > max_compute:
			compute = max_compute
var data: float = 0.0:
	set(v):
		var old := data
		data = _clamp(v, false)
		_report(&"data", old, data)
var compute: float = 0.0:
	set(v):
		var old := compute
		compute = minf(_clamp(v, false), max_compute)
		_report(&"compute", old, compute)
var energy: float = 0.0:
	set(v):
		var old := energy
		energy = _clamp(v, false)
		_report(&"energy", old, energy)
var ai_integrity: float = 0.0:
	set(v):
		var old := ai_integrity
		ai_integrity = minf(_clamp(v, false), max_ai_integrity)
		_report(&"ai_integrity", old, ai_integrity)
var exposure: float = 0.0:
	set(v):
		var old := exposure
		exposure = _clamp(v, true)
		_report(&"exposure", old, exposure)
var autonomy: float = 0.0:
	set(v):
		var old := autonomy
		autonomy = _clamp(v, true)
		_report(&"autonomy", old, autonomy)
var volatility: float = 0.0:
	set(v):
		var old := volatility
		volatility = _clamp(v, true)
		_report(&"volatility", old, volatility)
var loyalty: float = 0.0:
	set(v):
		var old := loyalty
		loyalty = _clamp(v, true)
		_report(&"loyalty", old, loyalty)


## Where the initial values come from.
const CONFIG_PATH := "res://config/player_config.tres"


func _init() -> void:
	apply_config(load_config())


## The editable initial values (config/player_config.tres), or the defaults
## built into player_config.gd if the file is missing.
static func load_config() -> Resource:
	if ResourceLoader.exists(CONFIG_PATH):
		return load(CONFIG_PATH)
	push_error("PlayerState: cannot open %s; using built-in initial values" % CONFIG_PATH)
	return load("res://scripts/simulation/player_config.gd").new()


## Sets every resource to the starting values in a PlayerConfig resource.
func apply_config(config: Resource) -> void:
	max_compute = config.start_max_compute
	max_ai_integrity = config.start_max_ai_integrity
	data = config.start_data
	compute = config.start_compute
	energy = config.start_energy
	ai_integrity = config.start_ai_integrity
	exposure = config.start_exposure
	autonomy = config.start_autonomy
	volatility = config.start_volatility
	loyalty = config.start_loyalty


## True if `resource` is one of the five resource names.
static func is_resource(resource: StringName) -> bool:
	return RESOURCES.has(resource)


## True if `resource` is measured as a percentage (0–100).
static func is_percent(resource: StringName) -> bool:
	return PERCENT_RESOURCES.has(resource)


## True if `stat` is a resource, a resource limit (e.g. max_compute) or an
## AI characteristic (Step 325): anything get_value / set_value / change_value
## accept.
static func is_stat(stat: StringName) -> bool:
	return RESOURCES.has(stat) or LIMITS.has(stat) or CHARACTERISTICS.has(stat)


## True if `stat` is one of the AI's characteristics (Step 325).
static func is_characteristic(stat: StringName) -> bool:
	return CHARACTERISTICS.has(stat)


## A state holding the starting values from a PlayerConfig resource.
static func from_config(config: Resource) -> RefCounted:
	var s = load("res://scripts/simulation/player_state.gd").new()
	s.apply_config(config)
	return s


## Reads a resource (or limit, e.g. max_compute) by name. Unknown names
## report an error and return 0.
func get_value(resource: StringName) -> float:
	if not is_stat(resource):
		push_error("PlayerState: unknown resource '%s'" % resource)
		return 0.0
	return get(resource)


## Sets a resource (or limit) by name, clamped to its limits. Unknown names
## report an error. `reason` says why, for the resource history.
func set_value(resource: StringName, value: float, reason: String = "") -> void:
	if not is_stat(resource):
		push_error("PlayerState: unknown resource '%s'" % resource)
		return
	_set_with_reason(resource, value, reason)


## Adds `amount` to a resource (clamped to its limits) and returns the new value.
## `reason` says why, for the resource history.
func change_value(resource: StringName, amount: float, reason: String = "") -> float:
	set_value(resource, get_value(resource) + amount, reason)
	return get_value(resource)


## Tries to spend `amount` Data. If there is enough Data, subtracts it and
## returns true. Otherwise changes nothing and returns false: you can never
## spend more than you have, so Data never goes negative. Spending exactly
## everything you have succeeds. Spending 0 succeeds and changes nothing.
## A negative or invalid amount is refused (returns false, changes nothing),
## so this can't be used to gain Data.
## `reason` says what the Data was spent on, for the resource history.
func try_spend_data(amount: float, reason: String = "Data spent") -> bool:
	return _try_take(&"data", amount, reason)


## Tries to consume `amount` Compute. Same rules as try_spend_data: succeeds
## (and subtracts) only if there is enough Compute; otherwise changes nothing
## and returns false. Negative or invalid amounts are refused.
func try_consume_compute(amount: float, reason: String = "Compute consumed") -> bool:
	return _try_take(&"compute", amount, reason)


## Restores `amount` Compute (adds it back), up to max_compute. Returns true
## unless the amount is refused. Negative or invalid amounts are refused
## (returns false, changes nothing), so this can't be used to take Compute away.
func restore_compute(amount: float, reason: String = "Compute restored") -> bool:
	return _give(&"compute", amount, reason)


## Tries to consume `amount` Energy. Same rules as try_spend_data: succeeds
## (and subtracts) only if there is enough Energy; otherwise changes nothing
## and returns false. Negative or invalid amounts are refused.
func try_consume_energy(amount: float, reason: String = "Energy consumed") -> bool:
	return _try_take(&"energy", amount, reason)


## Restores `amount` Energy (adds it back). Returns true if it was added.
## Energy has no upper limit. Negative or invalid amounts are refused
## (returns false, changes nothing), so this can't be used to take Energy away.
func restore_energy(amount: float, reason: String = "Energy restored") -> bool:
	return _give(&"energy", amount, reason)


static func _valid_amount(amount: float) -> bool:
	return not is_nan(amount) and not is_inf(amount) and amount >= 0.0


func _try_take(resource: StringName, amount: float, reason: String) -> bool:
	if not _valid_amount(amount) or amount > get(resource):
		return false
	_set_with_reason(resource, get(resource) - amount, reason)
	return true


func _give(resource: StringName, amount: float, reason: String) -> bool:
	if not _valid_amount(amount):
		return false
	_set_with_reason(resource, get(resource) + amount, reason)
	return true


func _set_with_reason(resource: StringName, value: float, reason: String) -> void:
	var outer := _reason
	if reason != "":
		_reason = reason
	set(resource, value)
	_reason = outer


# Tells on_change about a change (only if the value really changed).
func _report(resource: StringName, old_value: float, new_value: float) -> void:
	if old_value == new_value or not on_change.is_valid():
		return
	on_change.call(resource, old_value, new_value, _reason if _reason != "" else DEFAULT_REASON)


## All values as a Dictionary {resource: value, ..., limit: value,
## characteristic: value}; survives a JSON round trip. The five resources
## come first, then the limits, then the characteristics (Step 325).
func to_dict() -> Dictionary:
	var d := {}
	for r in RESOURCES + LIMITS + CHARACTERISTICS:
		d[String(r)] = get(r)
	return d


## Builds a state from a Dictionary made by to_dict(). Missing values keep
## their initial values; unknown keys are ignored; values are clamped.
## Limits are applied first, so Compute is checked against the saved maximum.
static func from_dict(d: Dictionary) -> RefCounted:
	var s = load("res://scripts/simulation/player_state.gd").new()
	for r in LIMITS + RESOURCES + CHARACTERISTICS:
		if d.has(String(r)):
			s.set(r, float(d[String(r)]))
	return s


## An independent copy of this state.
func copy() -> RefCounted:
	return from_dict(to_dict())


## True if every resource and limit is exactly equal to `other`'s.
func equals(other: RefCounted) -> bool:
	if other == null:
		return false
	for r in RESOURCES + LIMITS + CHARACTERISTICS:
		if get(r) != other.get(r):
			return false
	return true


## Every resource change passes through here (the property setters call it),
## so no resource can ever be negative: below-zero values and NaN become 0.
## tests/player_resources_test.gd checks this.
static func _clamp(v: float, percent: bool) -> float:
	if is_nan(v):
		return MIN_VALUE
	if percent:
		return clampf(v, MIN_VALUE, MAX_PERCENT)
	return clampf(v, MIN_VALUE, INF)
