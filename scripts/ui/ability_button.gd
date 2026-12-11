extends Button
## Systems screen: activates one ability (default: Entropy Pulse) on the
## selected sector (click a sector bar) of the country selected on the world
## map, following the normal gameplay rules.
##
## UI only: activation goes through Abilities.use(), which checks every
## requirement first (required upgrade, influence in the target, cooldown,
## resource costs). The button is enabled only when a target is chosen and
## nothing stands in the way; otherwise its tooltip lists every reason. The
## tooltip also shows the target and the damage: base damage and the damage
## after the target sector's modifiers (Resilience), separately.
##
## Cooldown timer: after a use, the button counts the cooldown down on its
## label ("Entropy Pulse: ready in 23 h") one simulated hour per sim tick,
## and returns to "Activate …" when it's ready.
##
## Generic: set ability_id to make a button for any ability.

## The world map whose selected country is targeted (WorldMap node).
@export var map: Control
## The Systems screen's sector grid whose selected sector is targeted.
@export var sectors: Control
## The ability to activate (an id from data/abilities/abilities.json).
@export var ability_id: String = "entropy_pulse"
## Confirmation panel (AbilityConfirmPanel) shown before using the ability;
## it previews costs and effects and uses the ability on Confirm. Without one
## the button uses the ability straight away.
@export var confirm_panel: Control
## Chooser for the ability a target_type "ability" ability (Cognitive Reset)
## is aimed at (AbilityTargetSelector).
@export var target_abilities: Control
## Button text; %s is the ability's name.
@export var label_format: String = "Activate %s"
## Button text while the ability cools down: the cooldown timer (%s = the
## ability's name, %d = simulated hours left).
@export var cooldown_format: String = "%s: ready in %d h"

var _abilities: Node
var _world: Node


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	_abilities = get_node_or_null(^"/root/Abilities")
	_world = get_node_or_null(^"/root/WorldState")
	if map == null or sectors == null or _world == null or _abilities == null:
		disabled = true
		text = label_format % ability_id
		push_warning("AbilityButton: missing map, sector grid, WorldState or Abilities")
		set_process(false)
		return
	# The ability itself may be missing for now (e.g. data being reloaded):
	# refresh() keeps the button disabled until it exists.
	pressed.connect(activate)
	refresh()


# Requirements depend on many things (resources, upgrades, influence,
# cooldown, selection), so the button re-checks every frame while shown.
func _process(_delta: float) -> void:
	if is_visible_in_tree():
		refresh()


## Activates the ability on the current target (does nothing if it can't be
## used): opens the confirmation panel if there is one (returns false; the
## panel uses it on Confirm), otherwise uses it at once (returns true if used).
func activate() -> bool:
	if disabled:
		return false
	if confirm_panel:
		confirm_panel.open(ability_id, map.selected_region_id, current_target())
		return false
	var ok: bool = _abilities.use(ability_id, map.selected_region_id, current_target())
	refresh()
	return ok


## What the ability would be aimed at in the selected country: the chosen
## sectors (a list) for a multi-sector ability, otherwise the current sector.
func current_target() -> Variant:
	var d = _abilities.get_definition(ability_id)
	if d != null and d.targets_ability():
		return target_abilities.get_target_id() if target_abilities else ""
	if d != null and d.targets_multiple_sectors():
		return sectors.selected_sector_ids.duplicate()
	return sectors.selected_sector_id


## Re-checks whether the ability can be used and updates the tooltip.
func refresh() -> void:
	var d = _abilities.get_definition(ability_id)
	if d == null:   # the ability doesn't exist (now)
		disabled = true
		text = label_format % ability_id
		tooltip_text = "Unknown ability '%s'" % ability_id
		return
	var cid: String = map.selected_region_id
	var target: Variant = current_target()
	var lines := PackedStringArray([d.name])
	var reasons := PackedStringArray()
	if not d.needs_country():
		cid = ""   # aimed at the AI itself or an ability: no country needed
	elif cid == "" or not _world.has_country(cid):
		reasons.append("Select a country on the world map")
	if d.targets_multiple_sectors():
		var n: int = target.size()
		if n == 0:
			reasons.append("Ctrl-click sector bars to choose the target sectors%s" % ("" if d.max_targets == 0 else " (up to %d)" % d.max_targets))
		elif d.max_targets > 0 and n > d.max_targets:
			reasons.append("Choose at most %d sectors (%d selected)" % [d.max_targets, n])
	elif d.needs_sector_choice() and target == &"":
		reasons.append("Click a sector bar to choose the target sector")
	var sids: Array = _abilities.get_target_sectors(ability_id, cid, target) if reasons.is_empty() else []
	var resilience := -1.0   # -1 = no target yet, or the target sectors' Resilience differs
	if d.is_global():
		lines.append("Target: your AI (global)")
	elif d.targets_ability():
		var ta = _abilities.get_definition(String(target))
		lines.append("Target: %s's cooldown (%d h left)" % [ta.name, _abilities.get_cooldown_remaining(ta.id)] if ta else "Target: choose an ability on cooldown in the drop-down above")
	elif d.targets_country() and not d.affects_sectors() and not sids.is_empty():
		lines.append("Target: %s" % _country_name(cid))
		sids = []
	if not sids.is_empty():
		var c = _world.get_country(cid)
		if d.target_type == "random_sector":
			lines.append("Target: a random sector of %s" % _country_name(cid))
		elif d.targets_country():
			lines.append("Target: %s (all %d sectors)" % [_country_name(cid), sids.size()])
		elif d.targets_multiple_sectors():
			lines.append("Target: %s's %s (%d sector%s)" % [_country_name(cid), ", ".join(sids.map(func(s): return _world.get_sector_name(s))), sids.size(), "" if sids.size() == 1 else "s"])
		else:
			lines.append("Target: %s's %s" % [_country_name(cid), _world.get_sector_name(sids[0])])
		var res: Array = sids.map(func(s): return c.get_sector(s).get_effective_resilience())
		if res.all(func(r): return r == res[0]):
			resilience = res[0]
	if d.applies_status_effect():
		lines.append(status_effect_text(_world, d, resilience))
		if not sids.is_empty():
			var adapt_line := adaptation_text(_world, d, cid, sids)
			if adapt_line != "":
				lines.append(adapt_line)
	elif d.effect_strength <= 0.0:
		pass   # no Health damage (e.g. a Stress-only ability)
	elif d.splits_strength():
		lines.append(split_damage_text(_abilities, _world, ability_id, cid if not sids.is_empty() else "", target))
	elif not sids.is_empty():
		lines.append(damage_text(_abilities, ability_id, cid, sids[0], resilience))
	else:
		lines.append("Base damage: %s" % _num(_abilities.get_base_damage(ability_id)))
	if d.adds_stress():
		lines.append("Stress: +%s–%s (random, before Resilience)" % [_num(d.stress_min), _num(d.stress_max)])
	var strength: float = _abilities.get_strength_factor_for(cid if not sids.is_empty() or d.targets_country() else "", ability_id)
	if not is_equal_approx(strength, 1.0) and (d.effect_strength > 0.0 or d.adds_stress() or d.gives_influence() or d.gives_resources()):
		lines.append("Ability strength ×%s (included above/below)" % _num(strength))
	if d.gives_resources():
		lines.append(gains_text(_abilities, ability_id))
	if d.ai_status_effect != "":
		lines.append(ai_status_text(_abilities, d))
	if d.purges_negative_effects > 0:
		var neg: Array = _abilities.get_negative_ai_effects()
		lines.append("Removes %s" % (", ".join(neg.slice(0, d.purges_negative_effects).map(func(e): return e.name)) if not neg.is_empty() else "%d negative AI status effect%s" % [d.purges_negative_effects, "" if d.purges_negative_effects == 1 else "s"]))
	if d.targets_ability():
		lines.append("Resets the chosen ability's cooldown (must be unlocked and cooling down)")
	for l in catastrophe_lines(_abilities, _world, d):
		lines.append(l)
	for l in conflict_lines(ability_id):
		lines.append(l)
	if d.gives_influence():
		lines.append(influence_text(_abilities, _world, ability_id, cid if reasons.is_empty() else ""))
	for m in d.modifiers:
		lines.append("For %d h: %s%s" % [d.duration, modifier_text(m), " (everywhere)" if d.is_global() else " (target country only)"])
	if d.target_influence_below > 0.0:
		lines.append("Only where AI influence is below %s%%" % _num(d.target_influence_below))
	if d.neighbor_influence_min > 0.0:
		lines.append("Target must border a country with %s%%+ AI influence" % _num(d.neighbor_influence_min))
	if d.has_timed_modifiers():
		var active: int = _abilities.get_effect_remaining(ability_id, cid)
		if active > 0:
			lines.append("Active%s: %d h left" % ["" if d.is_global() else " in " + _country_name(cid), active])
	if d.target_health_below > 0.0:
		lines.append("Only on an already weakened sector (Health below %s)" % _num(d.target_health_below))
	lines.append(exposure_text(_abilities, ability_id))
	var cd_line := cooldown_text(_abilities, ability_id)
	if cd_line != "":
		lines.append(cd_line)
	for p in _abilities.get_problems(ability_id, cid if reasons.is_empty() else "", target if reasons.is_empty() else null):
		reasons.append(p.message)
	if not reasons.is_empty():
		lines.append("Can't activate yet:")
		for r in reasons:
			lines.append("• " + r)
	disabled = not reasons.is_empty()
	var left: int = _abilities.get_cooldown_remaining(ability_id)
	var label := cooldown_format % [d.name, left] if left > 0 else label_format % d.name
	if text != label:
		text = label
	var tip := "\n".join(lines)
	if tooltip_text != tip:
		tooltip_text = tip

## The cooldown a use would start now when something changes it (Step 330),
## e.g. "Cooldown: 54 h (base 36 h; Processing Lag: ability cooldowns +50%, 20 h
## left)". "" if the ability has none.
static func cooldown_text(abilities: Node, id: String) -> String:
	var d = abilities.get_definition(id)
	if d == null or d.cooldown <= 0:
		return ""
	var hours: int = abilities.get_cooldown_hours(id)
	if hours == d.cooldown:
		return ""   # unchanged: shown only when something lengthens or shortens it
	var why := PackedStringArray()
	var root: Node = Engine.get_main_loop().root if Engine.get_main_loop() is SceneTree else null
	var mal: Node = root.get_node_or_null(^"Malfunctions") if root else null
	if mal:
		for l in mal.describe_active():
			if l.contains("ability cooldowns"):
				why.append(l)
	return "Cooldown: %d h (base %d h%s)" % [hours, d.cooldown, "" if why.is_empty() else "; " + "; ".join(why)]


func _country_name(cid: String) -> String:
	var data = map.get_data() if map.has_method("get_data") else null
	return data.get_region(cid).name if data and data.has_region(cid) else cid


## "Base damage: 10\nAfter Resilience 20%: 8": the two damage lines shown in
## ability tooltips (base damage, and damage after the target sector's
## modifiers).
static func damage_text(abilities: Node, id: String, country_id: String, sector_id: StringName, resilience: float) -> String:
	return "Base damage: %s\nAfter Resilience %s%%: %s" % [
		_num(abilities.get_base_damage(id)), _num(resilience),
		_num(abilities.get_adjusted_damage(id, country_id, sector_id))]


## Damage lines for an ability that splits its strength across several
## sectors (a whole country, or several chosen sectors): base damage in total
## and per sector, and, with a target country, the damage after each target
## sector's Resilience, per sector (a range if they differ) and in total, e.g.
##   "Base damage: 10 in total, 0.83 per sector"
##   "After Resilience: 0.67 per sector, 8 in total"
static func split_damage_text(abilities: Node, world: Node, id: String, country_id: String, target: Variant = &"") -> String:
	var per_base: float = abilities.get_base_damage_per_sector(id, country_id, target)
	var base := "Base damage: %s in total" % _num(abilities.get_base_damage(id))
	if per_base > 0.0:
		base += ", %s per sector" % _num(per_base)
	if country_id == "":
		return base
	var sids: Array = abilities.get_target_sectors(id, country_id, target)
	if sids.is_empty():
		return base
	var per: Array = sids.map(func(s): return abilities.get_adjusted_damage(id, country_id, s, target))
	var lo: float = per.min()
	var hi: float = per.max()
	var each := _num(lo) if is_equal_approx(lo, hi) else "%s–%s" % [_num(lo), _num(hi)]
	return base + "\nAfter Resilience: %s per sector, %s in total" % [each, _num(abilities.get_total_adjusted_damage(id, country_id, target))]


## Influence line(s) for an ability that adds AI influence: the base gain
## and, with a target country, the gain after its Security, e.g.
##   "Influence: base +5%"
##   "After Security 40: +3.5% (5% → 8.5%)"
static func influence_text(abilities: Node, world: Node, id: String, country_id: String) -> String:
	var d = abilities.get_definition(id)
	var out := "Influence: base +%s%%" % _num(d.influence_gain)
	var c = world.get_country(country_id) if country_id != "" else null
	if c == null:
		return out
	var gain: float = abilities.get_adjusted_influence(id, country_id)
	return out + "\nAfter Security %s: +%s%% (%s%% → %s%%)" % [_num(roundf(c.security)), _num(gain), _num(snappedf(c.ai_influence, 0.1)), _num(snappedf(minf(100.0, c.ai_influence + gain), 0.1))]


## Resource gains: "Gives: +15 AI Integrity (85 → 100)", noting when a
## limit cuts it ("+5 now, at its limit").
static func gains_text(abilities: Node, id: String) -> String:
	var parts := PackedStringArray()
	var g: Dictionary = abilities.get_resource_gains(id)
	for r in g:
		var name := String(r).replace("ai_", "AI ").capitalize() if r != "ai_integrity" else "AI Integrity"
		var line := "+%s %s (%s → %s)" % [_num(g[r].base * abilities.get_strength_factor(id)), name, _num(floorf(g[r].before)), _num(floorf(g[r].after))]
		if g[r].amount + 0.001 < g[r].base * abilities.get_strength_factor(id):
			line += ", +%s now: at its limit" % _num(g[r].amount)
		parts.append(line)
	return "Gives: " + "; ".join(parts)


## "Also places Overheating on your AI for 12 h (negative): Integrity decay +1"
static func ai_status_text(abilities: Node, d: RefCounted) -> String:
	var e: Dictionary = abilities.get_ai_status_definition(d.ai_status_effect)
	if e.is_empty():
		return "Places unknown AI status effect '%s'" % d.ai_status_effect
	var hours: int = d.duration if d.duration > 0 else e.duration_ticks
	return "Also places %s on your AI for %d h%s: %s" % [e.name, hours, " (negative)" if e.negative else "", ", ".join(e.modifiers.map(func(m): return modifier_text(m)))]


## Lines describing world events and world meter changes, e.g.
##   "Starts one random world event (24–48 h): Cascade Failure, Market Panic…"
##   "Strategic Crisis +40 (0 → 40); fades 0.5 per hour"
##   "  each point: Stability lost per hour (every country) +0.01, …"
##   "  at 100: Global Standstill"
static func catastrophe_lines(abilities: Node, world: Node, d: RefCounted) -> PackedStringArray:
	var out := PackedStringArray()
	if d.global_influence_requirement > 0.0:
		out.append("Needs %s%% global AI influence" % _num(d.global_influence_requirement))
	var evs: Array = d.world_events.map(func(ev): return abilities.get_world_event_definition(ev)).filter(func(e): return not e.is_empty())
	if evs.size() == 1:
		out.append("Starts world event %s (%d h): %s" % [evs[0].name, evs[0].duration_ticks, ", ".join(evs[0].modifiers.map(func(m): return modifier_text(m)))])
	elif evs.size() > 1:
		var hours: Array = evs.map(func(e): return e.duration_ticks)
		out.append("Starts one random world event (%s h): %s" % [str(hours.min()) if hours.min() == hours.max() else "%d–%d" % [hours.min(), hours.max()], ", ".join(evs.map(func(e): return e.name))])
	for mid in d.meter_changes:
		var def: Dictionary = world.get_meter_definition(mid) if world.has_method("get_meter_definition") else {}
		if def.is_empty():
			continue
		var now: float = world.get_meter(mid)
		var gain: float = d.meter_changes[mid] * abilities.get_strength_factor(d.id)
		out.append("%s %s (%s → %s); fades %s per hour" % [def.name, _signed(gain), _num(roundf(now)), _num(roundf(clampf(now + gain, 0.0, 100.0))), _num(def.decay_per_hour)])
		var per := PackedStringArray()
		for k in def.per_point:
			per.append("%s +%s" % [modifier_label(k), _num(def.per_point[k])])
		if not per.is_empty():
			out.append("  each point: " + ", ".join(per))
		for th in def.thresholds:
			if th.world_event != "":
				out.append("  at %s: %s" % [_num(th.at), abilities.get_world_event_definition(th.world_event).get("name", th.world_event)])
	return out


static func modifier_label(target: String) -> String:
	var mods = Engine.get_main_loop().root.get_node_or_null(^"Modifiers") if Engine.get_main_loop() else null
	return mods.get_label(target) if mods else target.capitalize()


## Lines for the conflicts (anti-synergies) an ability is part of, e.g.
##   "Conflict: Leviathan + Hibernation: Hibernation's upkeep reduction
##    becomes 50% instead of 100% (needs Leviathan)"
static func conflict_lines(id: String) -> PackedStringArray:
	var out := PackedStringArray()
	var root: Node = Engine.get_main_loop().root if Engine.get_main_loop() is SceneTree else null
	var anti: Node = root.get_node_or_null(^"AntiSynergies") if root else null
	if anti == null:
		return out
	for cid in anti.get_conflicts_for_ability(id):
		var c: Dictionary = anti.get_definition(cid)
		var unmet: Array = anti.describe_requirements(cid).filter(func(r): return not r[1] and not String(r[0]).ends_with(" running"))
		var state := "in force" if anti.is_active(cid) else ("applies while this runs" if unmet.is_empty() else "needs " + ", ".join(unmet.map(func(r): return r[0])))
		out.append("Conflict: %s: %s (%s)" % [c.name, c.result, state])
	return out


## One timed modifier as text: "AI growth ×2", "Spread threshold ×0",
## "Influence growth +50%", "Max Compute +20".
static func modifier_text(m: Dictionary) -> String:
	var mods = Engine.get_main_loop().root.get_node_or_null(^"Modifiers") if Engine.get_main_loop() else null
	var label: String = mods.get_label(m.target) if mods else String(m.target).capitalize()
	match String(m.operation):
		"multiply":
			return "%s ×%s" % [label, _num(m.value)]
		"percent":
			return "%s %s%%" % [label, _signed(m.value)]
	return "%s %s" % [label, _signed(m.value)]


## Same as split_damage_text for a whole country (kept for callers).
static func country_damage_text(abilities: Node, world: Node, id: String, country_id: String) -> String:
	return split_damage_text(abilities, world, id, country_id)

## For an ability that places a timed status effect: its name and duration,
## and what it does each hour, base and (when a target sector is known,
## resilience >= 0) after that sector's Resilience, e.g.
##   "Applies Signal Decay for 6 h"
##   "Per hour: base −5 Health, after Resilience 20%: −4"
##   "Recovery while active: −50% (after Resilience 20%: −40%)"
static func status_effect_text(world: Node, d: RefCounted, resilience: float) -> String:
	var e: Dictionary = world.get_status_effect_definition(StringName(d.status_effect))
	if e.is_empty():
		return "Applies unknown status effect '%s'" % d.status_effect
	var out := PackedStringArray(["Applies %s for %d h%s" % [e.name, d.duration, " to every sector" if d.targets_country() else " to each chosen sector" if d.targets_multiple_sectors() else ""]])
	var weak := func(v: float) -> float: return v * (1.0 - resilience / 100.0) if v < 0.0 and resilience >= 0.0 else v
	var hp: float = e.health_per_tick
	if hp != 0.0:
		var line := "Per hour: base %s Health" % _signed(hp)
		if resilience >= 0.0 and hp < 0.0:
			line += ", after Resilience %s%%: %s" % [_num(resilience), _signed(weak.call(hp))]
		out.append(line)
	for k in [["recovery_percent", "%"], ["recovery_add", " per hour"]]:
		var v: float = e.get(k[0], 0.0)
		if v != 0.0:
			var line := "Recovery while active: %s%s" % [_signed(v), k[1]]
			if resilience >= 0.0 and v < 0.0:
				line += " (after Resilience %s%%: %s%s)" % [_num(resilience), _signed(weak.call(v)), k[1]]
			out.append(line)
	return "\n".join(out)


## "Adapted: Power has met Blackout before (Adaptation 10 → 22): its harm −11%"
## for a status-effect ability whose target sector(s) have met the effect
## before; "" if none has. Several sectors: the strongest adaptation.
static func adaptation_text(world: Node, d: RefCounted, country_id: String, sector_ids: Array) -> String:
	var best := {}
	var best_sid := &""
	for sid in sector_ids:
		var p: Dictionary = world.preview_adaptation(country_id, StringName(sid), StringName(d.status_effect))
		if p.repeat and (best.is_empty() or p.penalty > best.penalty):
			best = p
			best_sid = StringName(sid)
	if best.is_empty():
		return ""
	var e: Dictionary = world.get_status_effect_definition(StringName(d.status_effect))
	return "Adapted: %s has met %s before (Adaptation %s → %s): its harm −%s%%%s" % [world.get_sector_name(best_sid), e.get("name", d.status_effect), _num(best.now), _num(best.after), _num(best.penalty), " (at most)" if sector_ids.size() > 1 else ""]


static func _signed(v: float) -> String:
	return ("+" if v > 0.0 else "−") + _num(absf(v)) if v != 0.0 else "0"


## "Exposure: +3%" (with " (base 3%)" when upgrades change it): the Exposure a
## use adds, shown in ability tooltips.
static func exposure_text(abilities: Node, id: String) -> String:
	var base: float = abilities.get_definition(id).exposure_cost
	var gain: float = abilities.get_exposure_gain(id)
	return "Exposure: +%s%%" % _num(gain) + ("" if is_equal_approx(gain, base) else " (base %s%%)" % _num(base))


static func _num(v: float) -> String:
	v = snappedf(v, 0.01)   # e.g. 7.9999999 → 8 (shown as "8", not "8.0")
	return str(int(v)) if v == roundf(v) else str(v)
