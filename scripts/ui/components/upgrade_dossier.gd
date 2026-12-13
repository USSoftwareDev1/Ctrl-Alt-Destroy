extends VBoxContainer
## The upgrade dossier (Phase 23, visual-first pass): the AI Lab's details
## panel as pictures instead of paragraphs. The rendered icon on a lit
## pedestal with tier pips; one short description; every effect as an icon
## chip ("+20%" beside the Data glyph); synergies as partner icons; the
## requirements as small hex icons with a tick or a lock; cost and research
## time as chips. Names and full wording stay in the tooltips.
## Presentation only: it reads the upgrade, its node and the player's Data.

const ICON := preload("res://scripts/ui/components/icon_view.gd")
const GLYPHS := preload("res://scripts/ui/design/ui_glyphs.gd")
const SURF := preload("res://scripts/ui/design/ui_surfaces.gd")
const T := preload("res://scripts/ui/design/ui_tokens.gd")
const NODE := preload("res://scripts/ui/research_node.gd")

var _key := ""
var _upgrades: Node


func _ready() -> void:
	add_theme_constant_override(&"separation", 12)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_upgrades = get_node_or_null(^"/root/Upgrades")


## Shows an upgrade (rebuilds only when something it shows has changed).
func show_upgrade(id: String, node: Control) -> void:
	if _upgrades == null:
		return
	var d = _upgrades.get_definition(id)
	if d == null:
		return
	var pl := get_node_or_null(^"/root/Player")
	var have: float = pl.get_state().data if pl and pl.get_state() else 0.0
	var price: float = _upgrades.get_cost(id)
	var syn := get_node_or_null(^"/root/Synergies")
	var syn_state := ""
	if syn:
		for sid in syn.get_synergies_for(id):
			syn_state += "1" if syn.is_active(sid) else "0"
	var key := "%s|%s|%d|%s|%s|%s|%s" % [id, String(node.state), _upgrades.get_level(id), str(_upgrades.is_researching(id)), str(have >= price), syn_state, str(T.CYAN)]
	if key == _key:
		return
	_key = key
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_hero(id, d, node)
	if d.description != "":
		var desc := T.label(d.description, 15, T.TEXT_DIM, "ui_medium")
		desc.name = "Description"
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.max_lines_visible = 4
		add_child(desc)
	_section("Effects")
	var fx := HFlowContainer.new()
	fx.name = "Effects"
	fx.add_theme_constant_override(&"h_separation", 8)
	fx.add_theme_constant_override(&"v_separation", 8)
	add_child(fx)
	if d.modifiers.is_empty():
		fx.add_child(_chip("none", "—", "No direct effect", T.TEXT_DIM))
	for m in d.modifiers:
		var txt := NODE.describe_modifier(m)
		var sp := txt.find(" ")
		var val := txt.substr(0, sp) if sp > 0 else txt
		var what := txt.substr(sp + 1) if sp > 0 else ""
		var good := not val.begins_with("-") and not val.begins_with("−")
		var chip := _chip(glyph_for(String(m.get("target", ""))), val, short_label(what), T.TEAL if good else T.AMBER)
		chip.tooltip_text = txt
		fx.add_child(chip)
	if syn and not syn.get_synergies_for(id).is_empty():
		_section("Synergies")
		for sid in syn.get_synergies_for(id):
			add_child(_synergy_row(syn, sid))
	_section("Requires")
	add_child(_requirements(id, d, have, price))
	if not d.personality.is_empty() and not _upgrades.has_applied_personality(id):
		var warn := _chip("alert_level", "!", "Changes the AI's personality for good", T.AMBER)
		warn.tooltip_text = "\n".join(node.personality_lines(id))
		add_child(warn)
	if _upgrades.is_endgame_locked(id):
		add_child(_chip("collapse", "", "Unlocks in the endgame (Global Collapse above 75%)", T.RED))


func _section(title: String) -> void:
	var l := T.caption("◢ " + title, T.CYAN_DIM.lightened(0.35))
	add_child(l)


# The rendered icon on a pedestal, tier pips and state.
func _hero(id: String, d, node: Control) -> void:
	var box := Control.new()
	box.name = "Hero"
	box.custom_minimum_size = Vector2(0, 150)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic = ICON.new()
	ic.name = "Icon"
	ic.texture = ICON.icon_for("upgrade", id)
	ic.size = Vector2(124, 124)
	ic.position = Vector2(0, 4)
	var col: Color = T.TEAL if String(node.state) == "owned" else (T.CYAN if String(node.state) != "locked" else T.CYAN)
	ic.tint = col
	ic.locked = 0.8 if String(node.state) == "locked" or String(node.state) == "excluded" else 0.0
	ic.glow = 0.4
	box.add_child(ic)
	box.draw.connect(func():
		var base := Vector2(62, 138)
		for k in 3:
			var rx := 56.0 - k * 12.0
			var pts := PackedVector2Array()
			for i in 40:
				var a := TAU * i / 40.0
				pts.append(base + Vector2(cos(a) * rx, sin(a) * rx * 0.2))
			box.draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.07 + k * 0.05))
		# tier pips and the state, to the right of the icon
		var x0 := 140.0
		for i in int(d.tier):
			var p := Vector2(x0 + 8 + i * 16, 30)
			box.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6), p + Vector2(6, 0), p + Vector2(0, 6), p + Vector2(-6, 0)]), col)
		GLYPHS.draw(box, _state_glyph(String(node.state)), Vector2(x0 + 14, 70), 11.0, _state_color(String(node.state)), 1.8))
	var st := T.label(String(node.status_text), 15, _state_color(String(node.state)), "tech")
	st.position = Vector2(170, 59)
	box.add_child(st)
	var tier := T.label("TIER %d" % d.tier, 12, T.TEXT_DIM, "tech")
	tier.position = Vector2(140, 42)
	box.add_child(tier)
	add_child(box)


func _state_glyph(state: String) -> String:
	match state:
		"owned": return "ai_integrity"
		"researching": return "clock"
		"locked", "excluded": return "security"
	return "energy"


func _state_color(state: String) -> Color:
	match state:
		"owned": return T.TEAL
		"researching": return T.CYAN_SOFT
		"locked": return T.TEXT_MUTED
		"excluded": return T.RED
	return T.CYAN


# Prerequisites as small hex icons (tick when owned, lock when not), the
# cost chip (red when you can't afford it) and the research time.
func _requirements(id: String, d, have: float, price: float) -> Control:
	var row := HFlowContainer.new()
	row.name = "Requirements"
	row.add_theme_constant_override(&"h_separation", 8)
	row.add_theme_constant_override(&"v_separation", 8)
	for entry in d.prerequisites:
		var opts: PackedStringArray = _upgrades.prerequisite_options(entry)
		for i in opts.size():
			if i > 0:
				row.add_child(T.label("OR", 12, T.AMBER, "tech"))
			row.add_child(_mini(opts[i], _upgrades.get_level(opts[i]) > 0))
	var data_col := T.CYAN_SOFT if have >= price else T.RED
	var cost := _chip("data", _num(price), "Data", data_col)
	cost.tooltip_text = "Cost: %s Data (you have %s)" % [str(snappedf(price, 0.1)), str(floori(have))]
	row.add_child(cost)
	var hours: int = _upgrades.get_research_hours(id)
	if hours > 0 and _upgrades.get_level(id) == 0:
		var left: int = _upgrades.get_research_remaining(id) if _upgrades.is_researching(id) else hours
		var t := _chip("clock", "%dh" % left, "Research" if not _upgrades.is_researching(id) else "Left", T.CYAN_SOFT)
		row.add_child(t)
	return row


func _mini(uid: String, owned: bool) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(44, 44)
	var d = _upgrades.get_definition(uid)
	c.tooltip_text = "%s  ·  %s" % [d.name if d else uid, "owned" if owned else "not owned"]
	var ic = ICON.new()
	ic.texture = ICON.icon_for("upgrade", uid)
	ic.size = Vector2(34, 34)
	ic.position = Vector2(5, 5)
	ic.tint = T.TEAL if owned else T.CYAN
	ic.locked = 0.0 if owned else 0.75
	c.add_child(ic)
	c.draw.connect(func():
		var cc := Vector2(22, 22)
		var pts := PackedVector2Array()
		for i in 7:
			var a := deg_to_rad(60.0 * i)
			pts.append(cc + Vector2(cos(a), sin(a)) * 21.0)
		c.draw_polyline(pts, T.TEAL if owned else T.LINE_BRIGHT, 1.5, true)
		var badge := cc + Vector2(13, 13)
		c.draw_circle(badge, 7.0, T.BG_DEEP)
		if owned:
			c.draw_polyline(PackedVector2Array([badge + Vector2(-3.5, 0), badge + Vector2(-1, 2.6), badge + Vector2(3.6, -2.6)]), T.TEAL, 1.8, true)
		else:
			c.draw_rect(Rect2(badge + Vector2(-3.5, -1), Vector2(7, 5)), T.TEXT_MUTED)
			c.draw_arc(badge + Vector2(0, -1.5), 2.6, PI, TAU, 8, T.TEXT_MUTED, 1.5))
	return c


func _synergy_row(syn: Node, sid: String) -> Control:
	var s: Dictionary = syn.get_definition(sid)
	var active: bool = syn.is_active(sid)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	row.tooltip_text = "%s%s\n%s" % [String(s.get("name", sid)), "  (active)" if active else "", String(s.get("description", ""))]
	for uid in s.get("requires", []):
		row.add_child(_mini(String(uid), _upgrades.get_level(String(uid)) > 0))
	for m in s.get("modifiers", []):
		var txt := NODE.describe_modifier(m)
		var sp := txt.find(" ")
		var chip := _chip(glyph_for(String(m.get("target", ""))), txt.substr(0, sp) if sp > 0 else txt, "", T.TEAL if active else T.TEXT_DIM)
		chip.tooltip_text = txt
		row.add_child(chip)
	return row


## A chip: a glyph, a value in bold and a small label.
func _chip(glyph: String, value: String, label: String, col: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var face := T.PANEL_SUNKEN
	face.a = 1.0
	p.add_theme_stylebox_override(&"panel", SURF.plate(face, Color(col.r, col.g, col.b, 0.45), {"cut": 4, "slice": 6, "state": "sunken", "shadow": 0.0, "margin": 6}))
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := Control.new()
	g.custom_minimum_size = Vector2(20, 20)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.draw.connect(func(): GLYPHS.draw(g, glyph, Vector2(10, 10), 8.0, col, 1.5))
	h.add_child(g)
	if value != "":
		var v := T.label(value, 16, col, "mono_bold")
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(v)
	if label != "":
		var l := T.label(label, 13, T.TEXT_DIM, "ui_medium")
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		h.add_child(l)
	p.add_child(h)
	return p


## The glyph that best pictures a modifier target.
static func glyph_for(target: String) -> String:
	var t := target.to_lower()
	if t.contains("data"):
		return "data"
	if t.contains("compute"):
		return "compute"
	if t.contains("energy") or t.contains("upkeep"):
		return "energy"
	if t.contains("integrity"):
		return "ai_integrity"
	if t.contains("exposure") or t.contains("trace") or t.contains("awareness") or t.contains("detection"):
		return "exposure"
	if t.contains("research") or t.contains("time") or t.contains("cooldown"):
		return "clock"
	if t.contains("influence") or t.contains("spread") or t.contains("growth"):
		return "influence"
	if t.contains("stability"):
		return "stability"
	if t.contains("recovery") or t.contains("repair"):
		return "recovery_capacity"
	if t.contains("security") or t.contains("defense") or t.contains("resist"):
		return "security"
	if t.contains("crisis") or t.contains("collapse") or t.contains("decay") or t.contains("damage") or t.contains("strength"):
		return "crisis"
	return "digitalization"


static func _num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else str(snappedf(v, 0.1))


## A modifier's wording cut to its key words ("Passive Data generation" ->
## "PASSIVE DATA"), so a chip stays short; the full text is its tooltip.
static func short_label(what: String) -> String:
	var words := what.replace("(", "").replace(")", "").split(" ", false)
	var keep := PackedStringArray()
	for w in words:
		if w.to_lower() in ["the", "of", "a", "an", "per", "to", "and", "generation", "rate", "speed", "while", "when"]:
			continue
		keep.append(w)
		if keep.size() == 2:
			break
	return " ".join(keep).to_upper()
