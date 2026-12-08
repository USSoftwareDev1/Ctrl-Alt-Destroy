extends PanelContainer
## Confirmation panel shown before an ability is used: previews its resource
## costs and gameplay effects, then uses it on Confirm or closes on Cancel.
##
## UI only: everything shown comes from Abilities.preview(), which works the
## numbers out with the same calculations the real use does, without changing
## anything. While open it re-reads the preview every frame, so it stays
## accurate if resources, influence or Health change meanwhile; if the ability
## becomes unusable, Confirm is disabled and the reason is shown.
##
## Shows: the target; each resource cost with what the player has and what
## would remain after Confirm spends them;
## Exposure now → after; the cooldown it starts; and the gameplay effect:
## for an immediate hit each target sector's Health now → after with base
## and adjusted damage; for a status effect, the effect, its duration and
## what it does each hour (base and after Resilience).
##
## Esc or Cancel closes it without using the ability.

const ABILITY_BUTTON := preload("res://scripts/ui/ability_button.gd")

## Emitted after Confirm used the ability.
signal confirmed(ability_id: String)
## Emitted when closed without using the ability.
signal cancelled(ability_id: String)

## The world map (for country names).
@export var map: Control

var title_label: Label
var body_label: Label
var problem_label: Label
var confirm_button: Button
var cancel_button: Button

var ability_id: String = ""
var country_id: String = ""
var target: Variant = &""

var _abilities: Node
var _world: Node
var _confirming := false


func _ready() -> void:
	theme_type_variation = &"PromptPanel"
	# Same look as the start prompt, but fully opaque so the screen behind
	# doesn't show through the text.
	var sb = get_theme_stylebox(&"panel", &"PromptPanel")
	if sb is StyleBoxFlat:
		sb = sb.duplicate()
		sb.bg_color.a = 1.0
		add_theme_stylebox_override(&"panel", sb)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_abilities = get_node_or_null(^"/root/Abilities")
	_world = get_node_or_null(^"/root/WorldState")
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 12)
	add_child(box)
	title_label = Label.new()
	title_label.name = "Title"
	title_label.theme_type_variation = &"PromptTitle"
	box.add_child(title_label)
	body_label = Label.new()
	body_label.name = "Body"
	body_label.theme_type_variation = &"PromptText"
	box.add_child(body_label)
	problem_label = Label.new()
	problem_label.name = "Problems"
	problem_label.theme_type_variation = &"WarningText"
	problem_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(problem_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override(&"separation", 12)
	box.add_child(row)
	cancel_button = Button.new()
	cancel_button.name = "Cancel"
	cancel_button.text = "Cancel"
	cancel_button.custom_minimum_size = Vector2(120, 36)
	cancel_button.pressed.connect(cancel)
	row.add_child(cancel_button)
	confirm_button = Button.new()
	confirm_button.name = "Confirm"
	confirm_button.text = "Confirm"
	confirm_button.custom_minimum_size = Vector2(120, 36)
	confirm_button.pressed.connect(confirm)
	row.add_child(confirm_button)


## Opens the panel for one ability and target (a sector id, a list of sector
## ids, or &"" for a whole country).
func open(id: String, cid: String, tgt: Variant) -> void:
	ability_id = id
	country_id = cid
	target = tgt.duplicate() if typeof(tgt) == TYPE_ARRAY else tgt
	refresh()
	visible = true
	_center()


## Uses the ability as one transaction and closes. Returns true if used.
## Everything is re-checked at the moment of confirming; if anything is no
## longer satisfied the activation is cancelled with nothing changed and the
## panel stays open showing why. Repeated clicks can't activate twice: the
## panel ignores Confirm while a confirmation is in progress and closes
## before the ability is used.
func confirm() -> bool:
	if _confirming or not visible:
		return false
	_confirming = true
	refresh()   # re-validate now, with the latest resources and state
	if confirm_button.disabled:
		_confirming = false
		return false
	var id := ability_id
	visible = false
	var ok: bool = _abilities.use(ability_id, country_id, target)
	if ok:
		confirmed.emit(id)
	else:
		visible = true   # cancelled: nothing changed; show why
		refresh()
	_confirming = false
	return ok


## Closes without using the ability.
func cancel() -> void:
	if visible:
		visible = false
		cancelled.emit(ability_id)


func _process(_delta: float) -> void:
	if visible:
		refresh()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		cancel()
		get_viewport().set_input_as_handled()


## Re-reads the preview and updates the panel.
func refresh() -> void:
	var p: Dictionary = _abilities.preview(ability_id, country_id, target) if _abilities else {}
	if p.is_empty():
		title_label.text = "Unknown ability"
		body_label.text = ""
		problem_label.text = ""
		confirm_button.disabled = true
		return
	title_label.text = "Use %s?" % p.ability
	var lines := PackedStringArray()
	lines.append("Target: %s" % _target_text(p))
	lines.append("")
	lines.append("Cost")
	if p.costs.is_empty():
		lines.append("  none")
	for r in p.costs:
		var k: Dictionary = p.costs[r]
		lines.append("  %s %s  (%s → %s)" % [_num(k.cost), String(r).capitalize(), _num(floorf(k.have)), _num(floorf(k.after))])
	var e: Dictionary = p.exposure
	var exp_line := "  Exposure +%s%%  (%s%% → %s%%)" % [_num(e.gain), _num(snappedf(e.before, 0.1)), _num(snappedf(e.after, 0.1))]
	if not is_equal_approx(e.gain, e.base):
		exp_line += "  base %s%%" % _num(e.base)
	lines.append(exp_line)
	lines.append("  Cooldown: %s" % ("%d h" % p.cooldown if p.cooldown > 0 else "none"))
	lines.append("")
	lines.append("Effect")
	if not p.status_effect.is_empty():
		var se: Dictionary = p.status_effect
		lines.append("  Applies %s for %d h to %s" % [se.name, se.duration, _sector_names(p.sectors)])
		if se.health_per_tick != 0.0:
			lines.append("  Per hour: base %s Health%s" % [_signed(se.health_per_tick), _after_res(p.sectors, se.health_per_tick, "")])
		if se.get("recovery_percent", 0.0) != 0.0:
			lines.append("  Recovery: %s%%%s" % [_signed(se.recovery_percent), _after_res(p.sectors, se.recovery_percent, "%")])
		if se.get("recovery_add", 0.0) != 0.0:
			lines.append("  Recovery: %s per hour%s" % [_signed(se.recovery_add), _after_res(p.sectors, se.recovery_add, "")])
	elif p.get("random", false):
		lines.append("  Hits one random sector of %s" % _country_name(p.country))
	elif not p.sectors.is_empty() and p.sectors[0].get("base", 0.0) > 0.0:
		for s in p.sectors:
			lines.append("  %s: %s → %s  (base −%s, after Resilience −%s)" % [_world.get_sector_name(s.id), _num(snappedf(s.before, 0.1)), _num(snappedf(s.after, 0.1)), _num(s.base), _num(s.adjusted)])
		if p.sectors.size() > 1:
			var total := 0.0
			for s in p.sectors: total += s.adjusted
			lines.append("  Total: −%s Health" % _num(total))
	if not p.get("influence", {}).is_empty():
		var inf: Dictionary = p.influence
		lines.append("  AI influence in %s: %s%% → %s%%  (base +%s, after Security %s: +%s)" % [_country_name(p.country), _num(snappedf(inf.before, 0.1)), _num(snappedf(inf.after, 0.1)), _num(inf.base), _num(roundf(inf.security)), _num(inf.adjusted)])
	var gains: Dictionary = p.get("gains", {})
	for r in gains:
		var g: Dictionary = gains[r]
		lines.append("  %s: %s → %s  (+%s%s)" % ["AI Integrity" if r == "ai_integrity" else String(r).capitalize(), _num(floorf(g.before)), _num(floorf(g.after)), _num(g.amount), "" if is_equal_approx(g.amount, g.base) else ", base +%s" % _num(g.base)])
	if not p.get("ai_status", {}).is_empty():
		var se: Dictionary = p.ai_status
		lines.append("  Places %s on your AI for %d h%s: %s" % [se.name, se.duration, " (negative)" if se.negative else "", ", ".join(se.modifiers.map(func(m): return ABILITY_BUTTON.modifier_text(m)))])
	if _abilities.get_definition(ability_id).purges_negative_effects > 0:
		lines.append("  Removes %s" % (", ".join(p.purge) if not p.purge.is_empty() else "nothing (no negative AI status effect)"))
	if not p.get("target_ability", {}).is_empty():
		lines.append("  Resets %s's cooldown: %d h → ready" % [p.target_ability.name, p.target_ability.remaining])
	if not is_equal_approx(p.get("strength", 1.0), 1.0) and (not p.sectors.is_empty() and p.sectors[0].has("base") or not p.influence.is_empty() or not gains.is_empty()):
		lines.append("  Ability strength ×%s included" % _num(p.strength))
	for l in ABILITY_BUTTON.catastrophe_lines(_abilities, _world, _abilities.get_definition(ability_id)):
		lines.append("  " + l)
	for m in p.get("modifiers", []):
		lines.append("  For %d h: %s%s" % [p.duration, ABILITY_BUTTON.modifier_text(m), " (everywhere)" if p.get("global", false) else " (in %s only)" % _country_name(p.country)])
	if not p.get("stress", {}).is_empty():
		lines.append("  Stress: +%s–%s (random, before Resilience)" % [_num(p.stress.min), _num(p.stress.max)])
	var body := "\n".join(lines)
	if body_label.text != body:
		body_label.text = body
	var probs := "\n".join(Array(p.problems).map(func(m): return "Can't use: " + m))
	if problem_label.text != probs:
		problem_label.text = probs
	problem_label.visible = probs != ""
	confirm_button.disabled = not p.problems.is_empty()


func _target_text(p: Dictionary) -> String:
	var cname := _country_name(p.country)
	var d = _abilities.get_definition(ability_id)
	if d != null and d.is_global():
		return "your AI (global)"
	if d != null and d.targets_ability():
		var ta: Dictionary = p.get("target_ability", {})
		return "%s's cooldown (%d h left)" % [ta.name, ta.remaining] if not ta.is_empty() else "no ability chosen"
	if d != null and d.targets_country() and not d.affects_sectors():
		return cname
	if d != null and d.targets_country():
		return "all of %s (%d sectors)" % [cname, p.sectors.size()]
	return "%s's %s" % [cname, _sector_names(p.sectors)]


func _sector_names(sectors: Array) -> String:
	if sectors.size() == 12 and _abilities.get_definition(ability_id).targets_country():
		return "every sector"
	return ", ".join(sectors.map(func(s): return _world.get_sector_name(s.id)))


# ", after Resilience 20%: −4" for a harmful value when all target sectors
# share one Resilience (else per-sector Resilience applies, said generally).
func _after_res(sectors: Array, v: float, unit: String) -> String:
	if v >= 0.0 or sectors.is_empty():
		return ""
	var res: Array = sectors.map(func(s): return s.resilience)
	if not res.all(func(r): return r == res[0]):
		return " (each sector's Resilience weakens it)"
	return ", after Resilience %s%%: %s%s" % [_num(res[0]), _signed(v * (1.0 - res[0] / 100.0)), unit]


func _country_name(cid: String) -> String:
	var data = map.get_data() if map and map.has_method("get_data") else null
	return data.get_region(cid).name if data and data.has_region(cid) else cid


func _center() -> void:
	reset_size()
	var parent_size: Vector2 = get_parent_area_size() if get_parent() is Control else get_viewport_rect().size
	position = ((parent_size - size) / 2.0).round()


static func _signed(v: float) -> String:
	return ("+" if v > 0.0 else "−") + _num(absf(v)) if v != 0.0 else "0"


static func _num(v: float) -> String:
	v = snappedf(v, 0.01)
	return str(int(v)) if v == roundf(v) else str(v)
