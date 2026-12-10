extends RefCounted
## Influence spread: how much AI influence countries generate in the
## countries they are linked to, for one simulated hour.
##
## Pure simulation rules, no interface. A country whose AI influence is at or
## above spread_threshold generates influence in every country it is linked to
## in the connectivity graph:
##   spread_per_hour × link strength × (source influence ÷ 100)
##   × (1 − security_resistance × target Security ÷ 100)
##   × (1 − target influence ÷ 100)            (diminishing returns, if on)
## so stronger links, more influential sources and less secure targets spread
## faster, and a target slows down as it approaches complete control. A
## country receiving from several sources gains the sum; if that total would
## reach full_influence_snap (99.95) or more, it goes to exactly 100.
##
## Per-country modifiers (optional `mods`, the Modifiers global): for links
## into a country, "spread_threshold" changes the influence a neighbour needs
## before it spreads there (×0 = any neighbour with influence spreads),
## "influence_generation" (Step 314) multiplies all its passive gains, and
## "influence_received" multiplies what the country receives (all from
## get_value_for, so timed ability effects such as Collective Mind count).
##
## All amounts for an hour are worked out from the values at the start of
## that hour, before any are applied, so the result never depends on the
## order countries are processed in.


## Influence each country gains this hour: {country_id: amount}, only for
## countries that gain something and aren't already at 100. `growth` scales
## every amount (1 = normal; the "ai_growth" upgrade effect, see Player).
static func compute(world: Node, graph: RefCounted, config: Resource, growth: float = 1.0, mods: Node = null) -> Dictionary:
	var gains := {}
	if graph == null or config.spread_per_hour <= 0.0 or growth <= 0.0:
		return gains
	var resistance := clampf(config.security_resistance, 0.0, 1.0)
	for source_id in world.get_country_ids():
		var source = world.get_country(source_id)
		if source.ai_influence <= 0.0:
			continue
		var push: float = config.spread_per_hour * source.ai_influence / 100.0
		for link in graph.get_neighbors(source_id):
			var target = world.get_country(link.id)
			if target == null or target.ai_influence >= target.MAX_VALUE:
				continue
			var threshold: float = config.spread_threshold if mods == null else mods.get_value_for("spread_threshold", link.id, config.spread_threshold)
			if source.ai_influence < threshold:
				continue
			var received: float = 1.0 if mods == null else maxf(0.0, mods.get_value_for("influence_received", link.id, 1.0))
			# influence_generation (Step 314): the target's passive gains, once per link (separate from influence_received)
			received *= 1.0 if mods == null else maxf(0.0, mods.get_value_for("influence_generation", link.id, 1.0))
			var security_factor := clampf(1.0 - resistance * clampf(target.security, 0.0, 100.0) / 100.0, 0.0, 1.0)
			var amount: float = push * link.weight * security_factor * diminishing_factor(target.ai_influence, config) * growth * received
			if amount > 0.0:
				gains[link.id] = gains.get(link.id, 0.0) + amount
	# Full-influence rule: a total that would take a country to the snap level
	# (99.95) or above takes it to exactly 100.
	for id in gains.keys():
		gains[id] = snap_gain(world.get_country(id).ai_influence, gains[id], config)
	return gains


## The diminishing-returns factor (1 − I/100) for a country with influence I,
## or 1 if diminishing_returns is off.
static func diminishing_factor(current_influence: float, config: Resource) -> float:
	if not config.diminishing_returns:
		return 1.0
	return clampf(1.0 - clampf(current_influence, 0.0, 100.0) / 100.0, 0.0, 1.0)


## A gain adjusted for the full-influence rule: if adding `gain` to `current`
## would reach full_influence_snap (99.95 by default) or more, the gain is
## whatever takes the country to exactly 100. A positive gain to a country
## already at or above the snap level also takes it to exactly 100.
static func snap_gain(current: float, gain: float, config: Resource) -> float:
	if gain <= 0.0 or current >= 100.0:
		return gain if current < 100.0 else 0.0
	if current + gain >= config.full_influence_snap:
		return 100.0 - current
	return gain
