extends RefCounted
## Generates fictional starting attributes for CountryStates.
##
## Pure simulation code. Each country's numbers come only from the world seed
## and the country's identifier — never from real-world data.
##
## Deterministic: every country gets its own random stream, seeded from the
## world seed and its id. The same seed always gives exactly the same values,
## on every run and machine, whatever order countries are generated in or how
## many there are. Attributes are drawn in CountryState.ATTRIBUTES order.
##
## Fairness: with balance_resistance on (the default), the random values of
## the resistance attributes (and, counted in reverse, the vulnerability
## attributes) are shifted so every country has exactly the same total.
## Countries still differ in where their strengths and weaknesses lie, but
## none starts objectively easier to influence than another.

const CONFIG_PATH := "res://config/country_generation_config.tres"
const COUNTRY_STATE := preload("res://scripts/simulation/country_state.gd")


## Seed for one country's random stream, from the world seed and its id.
static func country_seed(world_seed: int, country_id: String) -> int:
	return ("%d:%s" % [world_seed, country_id]).hash()


## Fills every attribute of `state` (except derived ones, see
## CountryState.DERIVED_ATTRIBUTES) with a fictional starting value drawn
## from `config` ranges (then balanced, if enabled). Uses state.country_id.
static func generate(state: RefCounted, config: Resource) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = country_seed(config.world_seed, state.country_id)
	var values := {}
	for a in COUNTRY_STATE.ATTRIBUTES:
		if COUNTRY_STATE.DERIVED_ATTRIBUTES.has(a):
			continue   # worked out from other state (e.g. sectors), not generated
		var r := range_for(config, a)
		values[a] = rng.randf_range(r.x, r.y)
	if config.balance_resistance:
		_balance(values, config)
	for a in COUNTRY_STATE.ATTRIBUTES:
		if not values.has(a):
			continue
		var r := range_for(config, a)
		var v: float = values[a]
		if config.round_to > 0.0:
			v = snappedf(v, config.round_to)
		state.set(a, clampf(v, r.x, r.y))


## The balanced total every country's resistance score is set to: the sum of
## the midpoints of the balanced attributes' ranges.
static func resistance_target(config: Resource) -> float:
	var t := 0.0
	for a in balanced_attributes(config):
		var r := range_for(config, a)
		t += (r.x + r.y) / 2.0
	return snappedf(t, config.round_to) if config.round_to > 0.0 else t


## A country's resistance score: the sum of its resistance attributes plus,
## mirrored within their range, its vulnerability attributes.
static func resistance_score(state: RefCounted, config: Resource) -> float:
	var t := 0.0
	for a in balanced_attributes(config):
		t += _as_resistance(state.get(a), a, config)
	return t


## Attributes that take part in balancing, in a fixed order.
static func balanced_attributes(config: Resource) -> Array[StringName]:
	var out: Array[StringName] = []
	for a in COUNTRY_STATE.ATTRIBUTES:
		if COUNTRY_STATE.DERIVED_ATTRIBUTES.has(a):
			continue
		if config.resistance_attributes.has(String(a)) or config.vulnerability_attributes.has(String(a)):
			out.append(a)
	return out


## Range (min, max) for an attribute from the config, ordered and limited to 0–100.
static func range_for(config: Resource, attribute: StringName) -> Vector2:
	var r: Vector2 = config.ranges.get(String(attribute), config.ranges.get(attribute, config.default_range))
	var lo := clampf(minf(r.x, r.y), COUNTRY_STATE.MIN_VALUE, COUNTRY_STATE.MAX_VALUE)
	var hi := clampf(maxf(r.x, r.y), COUNTRY_STATE.MIN_VALUE, COUNTRY_STATE.MAX_VALUE)
	return Vector2(lo, hi)


## Loads the generation settings.
static func load_config() -> Resource:
	return load(CONFIG_PATH)


static func _as_resistance(v: float, a: StringName, config: Resource) -> float:
	if config.vulnerability_attributes.has(String(a)):
		var r := range_for(config, a)
		return r.x + r.y - v
	return v


# Shifts the balanced attributes (in resistance terms, staying inside their
# ranges) until their total equals the target, then rounds so the rounded
# total is exactly the target too.
static func _balance(values: Dictionary, config: Resource) -> void:
	var attrs := balanced_attributes(config)
	if attrs.is_empty():
		return
	var res := {}
	for a in attrs:
		res[a] = _as_resistance(values[a], a, config)
	var target := resistance_target(config)
	for _i in 100:
		var diff := target - _sum(res, attrs)
		if absf(diff) < 1e-9:
			break
		var free: Array[StringName] = []
		for a in attrs:
			var r := range_for(config, a)
			if (diff > 0.0 and res[a] < r.y) or (diff < 0.0 and res[a] > r.x):
				free.append(a)
		if free.is_empty():
			break
		var per := diff / free.size()
		for a in free:
			var r := range_for(config, a)
			res[a] = clampf(res[a] + per, r.x, r.y)
	var step: float = config.round_to
	if step > 0.0:
		for a in attrs:
			res[a] = snappedf(res[a], step)
		# Rounding can leave the total a few steps off: hand out the remainder
		# one step at a time, in fixed order, to attributes with room.
		var steps := roundi((target - _sum(res, attrs)) / step)
		var i := 0
		var guard := 0
		while steps != 0 and guard < 1000:
			var a: StringName = attrs[i % attrs.size()]
			var r := range_for(config, a)
			var nv: float = snappedf(res[a] + step * signi(steps), step)
			if nv >= r.x and nv <= r.y:
				res[a] = nv
				steps -= signi(steps)
			i += 1
			guard += 1
	for a in attrs:
		values[a] = _as_resistance(res[a], a, config)   # mirroring twice gives the value back


static func _sum(res: Dictionary, attrs: Array[StringName]) -> float:
	var s := 0.0
	for a in attrs:
		s += res[a]
	return s
