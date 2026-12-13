extends Control
## The Ability Deck (Phase 23, third pass): the Systems screen's visual way to
## choose and fire abilities, replacing the long drop-down list.
##
##   left    one tab per group (Attack, Spread, Defend, Resources, Stealth,
##           Endgame) with its colour, icon and how many abilities are ready
##   middle  the group's abilities as cards: a rendered icon, the name and its
##           state (READY, a cooldown ring, LOCKED, or what's missing)
##   right   the chosen ability in plain words: what it does, what it needs
##           as a target, what it costs, then the Activate button
##
## Groups, colours and descriptions come from data/ui/ability_groups.json.
## Presentation only: choosing a card points the existing AbilitySelector (and
## through it the ActivateAbilityButton) at that ability, and activation still
## goes through the normal rules. Secret abilities appear only once the
## selector lists them.

const GROUPS_PATH := "res://data/ui/ability_groups.json"
const ICON := preload("res://scripts/ui/components/icon_view.gd")
const SURF := preload("res://scripts/ui/design/ui_surfaces.gd")
const T := preload("res://scripts/ui/design/ui_tokens.gd")
const CARD_W := 112.0
const CARD_H := 148.0
const GAP := 12
const RAIL_W := 184.0
const CARDS_X := 216.0
const LOG_W := 290.0

## The AbilitySelector (kept as the source of truth for the chosen ability).
var selector: Node
## The ActivateAbilityButton; the deck places it under the details.
var button: Control
## The AbilityTargetSelector (shown only for abilities aimed at an ability).
var target_selector: Control
## The ability history list, placed in the deck's log column.
var history: Control

var groups: Array = []          # [{id, name, color, blurb, icon, abilities}]
var descriptions := {}
var current_group := ""
var tabs := {}                  # group id -> Button
var cards := {}                 # ability id -> Button

var _abilities: Node
var _player: Node
var _listed: Array = []
var _tab_box: VBoxContainer
var _card_grid: GridContainer
var _detail: Control
var _d_icon: TextureRect
var _d_name: Label
var _d_meta: Label
var _d_desc: Label
var _d_target: Label
var _diagram: Control
var _d_costs: HBoxContainer
var _d_state: Label
var _log_caption: Label
var _accum := 0.0
var _shown_ability := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_abilities = get_node_or_null(^"/root/Abilities")
	_player = get_node_or_null(^"/root/Player")
	_load_groups()
	_build()
	resized.connect(_relayout)
	if get_parent() is Control:
		(get_parent() as Control).resized.connect(_relayout)
	if _abilities:
		_abilities.abilities_loaded.connect(func(_n): _rebuild_cards.call_deferred())
	_relayout.call_deferred()


func _load_groups() -> void:
	groups.clear()
	var f := FileAccess.open(GROUPS_PATH, FileAccess.READ)
	var j = JSON.parse_string(f.get_as_text()) if f else null
	if j is Dictionary:
		groups = j.get("groups", [])
		descriptions = j.get("descriptions", {})


## A group's colour (palette name or hex).
static func color_of(spec: String) -> Color:
	match spec:
		"RED": return T.RED
		"AMBER": return T.AMBER
		"TEAL": return T.TEAL
		"VIOLET": return T.VIOLET
		"CYAN", "ACCENT": return T.CYAN
	return Color.from_string(spec, T.CYAN)


## The group an ability belongs to ("other" if none).
func group_of(id: String) -> String:
	for g in groups:
		if (g.abilities as Array).has(id):
			return String(g.id)
	return "other"


## Plain-English description of an ability.
func describe(id: String) -> String:
	return String(descriptions.get(id, ""))


func _all_groups() -> Array:
	var out := groups.duplicate()
	var listed := _listed_ids()
	var other := []
	for id in listed:
		if group_of(id) == "other":
			other.append(id)
	if not other.is_empty():
		out.append({"id": "other", "name": "Other", "color": "CYAN", "blurb": "Other abilities.", "icon": other[0], "abilities": other})
	return out


func _listed_ids() -> Array:
	if selector and selector.has_method("get_listed_ids"):
		return selector.get_listed_ids()
	return Array(_abilities.get_ids()) if _abilities else []


# ---- Building -------------------------------------------------------------------

func _build() -> void:
	var cap := T.caption("◢ Ability deck", T.CYAN)
	cap.name = "DeckCaption"
	cap.position = Vector2(18, 14)
	add_child(cap)
	var hint := T.label("Pick a group, pick an ability, choose its target, then activate.", 13, T.TEXT_DIM, "ui_medium")
	hint.name = "DeckHint"
	hint.position = Vector2(170, 10)
	add_child(hint)
	_tab_box = VBoxContainer.new()
	_tab_box.name = "GroupTabs"
	_tab_box.add_theme_constant_override(&"separation", 6)
	add_child(_tab_box)
	_card_grid = GridContainer.new()
	_card_grid.name = "Cards"
	_card_grid.add_theme_constant_override(&"h_separation", GAP)
	_card_grid.add_theme_constant_override(&"v_separation", GAP)
	add_child(_card_grid)
	_build_detail()
	_log_caption = T.caption("◢ Operations log", T.CYAN)
	_log_caption.name = "LogCaption"
	add_child(_log_caption)
	_rebuild_cards()


func _build_detail() -> void:
	_detail = Control.new()
	_detail.name = "Detail"
	_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_detail)
	_d_icon = ICON.new()
	_d_icon.name = "DetailIcon"
	_d_icon.position = Vector2(0, 0)
	_d_icon.size = Vector2(84, 84)
	_detail.add_child(_d_icon)
	_d_name = T.label("", 20, T.TEXT_BRIGHT, "display_bold")
	_d_name.name = "DetailName"
	_d_name.position = Vector2(96, 4)
	_detail.add_child(_d_name)
	_d_meta = T.label("", 13, T.TEXT_DIM, "tech")
	_d_meta.name = "DetailMeta"
	_d_meta.position = Vector2(96, 32)
	_detail.add_child(_d_meta)
	_d_state = T.label("", 13, T.TEAL, "tech")
	_d_state.name = "DetailState"
	_d_state.position = Vector2(96, 52)
	_d_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(_d_state)
	_d_desc = T.label("", 16, T.TEXT, "ui_medium")
	_d_desc.name = "DetailDescription"
	_d_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_d_desc.position = Vector2(0, 92)
	_detail.add_child(_d_desc)
	_d_target = T.label("", 14, T.CYAN_SOFT, "ui_medium")
	_d_target.name = "DetailTarget"
	_d_target.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(_d_target)
	# visual-first pass: the target as a little diagram (the sentence stays
	# as the tooltip); each step lights up once it is satisfied
	_d_target.visible = false
	_diagram = Control.new()
	_diagram.name = "TargetDiagram"
	_diagram.custom_minimum_size = Vector2(0, 58)
	_diagram.mouse_filter = Control.MOUSE_FILTER_PASS
	_diagram.draw.connect(_draw_diagram)
	_detail.add_child(_diagram)
	_d_costs = HBoxContainer.new()
	_d_costs.name = "DetailCosts"
	_d_costs.add_theme_constant_override(&"separation", 14)
	_detail.add_child(_d_costs)


func _rebuild_cards() -> void:
	_listed = _listed_ids()
	for c in _tab_box.get_children():
		c.queue_free()
	tabs.clear()
	var all := _all_groups()
	for g in all:
		var b := _make_tab(g)
		_tab_box.add_child(b)
		tabs[String(g.id)] = b
	var want := current_group
	if want == "" or not tabs.has(want):
		var cur: String = String(button.ability_id) if button else ""
		want = group_of(cur) if cur != "" else (String(all[0].id) if not all.is_empty() else "")
		if not tabs.has(want) and not all.is_empty():
			want = String(all[0].id)
	show_group(want)


func _make_tab(g: Dictionary) -> Button:
	var col := color_of(String(g.color))
	var b := Button.new()
	b.name = "Tab_" + String(g.id)
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 50)
	b.tooltip_text = String(g.blurb)
	_style_tab(b, col)
	var ic := ICON.new()
	ic.texture = ICON.icon_for("ability", String(g.icon))
	ic.tint = col
	ic.position = Vector2(6, 5)
	ic.size = Vector2(40, 40)
	b.add_child(ic)
	var nl := T.label(String(g.name).to_upper(), 14, T.TEXT_BRIGHT, "display")
	nl.name = "Name"
	nl.position = Vector2(54, 7)
	nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(nl)
	var cnt := T.label("", 11, col, "tech")
	cnt.name = "Count"
	cnt.position = Vector2(54, 27)
	cnt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(cnt)
	b.pressed.connect(show_group.bind(String(g.id)))
	b.set_meta(&"color", col)
	b.set_meta(&"group", g)
	return b


func _style_tab(b: Button, col: Color) -> void:
	var face := T.PANEL_RAISED
	face.a = 1.0
	var a := func(al: float) -> Color: return Color(col.r, col.g, col.b, al)
	var n := SURF.plate(face, T.LINE, {"cut": 5, "diag": true, "shadow": 0.5, "margin": 0})
	var h := SURF.plate(face.lerp(col, 0.08), a.call(0.7), {"cut": 5, "diag": true, "glow": a.call(0.16), "shadow": 0.55, "margin": 0})
	var p := SURF.plate(face.lerp(col, 0.16), col, {"cut": 5, "diag": true, "state": "pressed", "glow": a.call(0.22), "brackets": col.lightened(0.35), "shadow": 0.2, "margin": 0})
	b.add_theme_stylebox_override(&"normal", n)
	b.add_theme_stylebox_override(&"hover", h)
	b.add_theme_stylebox_override(&"pressed", p)
	b.add_theme_stylebox_override(&"hover_pressed", p)
	b.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())


## Shows one group's ability cards.
func show_group(id: String) -> void:
	current_group = id
	for gid in tabs:
		tabs[gid].button_pressed = gid == id
	for c in _card_grid.get_children():
		c.queue_free()
	cards.clear()
	var g: Dictionary = {}
	for x in _all_groups():
		if String(x.id) == id:
			g = x
	if g.is_empty():
		return
	var col := color_of(String(g.color))
	var first := ""
	for aid in g.abilities:
		if not _listed.has(aid) or _abilities.get_definition(aid) == null:
			continue
		var card := _make_card(String(aid), col)
		_card_grid.add_child(card)
		cards[String(aid)] = card
		if first == "":
			first = String(aid)
	# keep the chosen ability if it's in this group, otherwise pick the first
	if button and not cards.has(String(button.ability_id)) and first != "":
		choose(first)
	refresh()


func _make_card(id: String, col: Color) -> Button:
	var d = _abilities.get_definition(id)
	var b := Button.new()
	b.name = "Card_" + id
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(CARD_W, CARD_H)
	b.tooltip_text = "%s\n%s" % [d.name, describe(id)]
	_style_card(b, col)
	var ic := ICON.new()
	ic.name = "Icon"
	ic.texture = ICON.icon_for("ability", id)
	ic.tint = col
	ic.position = Vector2((CARD_W - 92) / 2.0, 8)
	ic.size = Vector2(92, 92)
	b.add_child(ic)
	var nl := T.label(d.name, 13, T.TEXT_BRIGHT, "ui_bold")
	nl.name = "Name"
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nl.position = Vector2(4, 104)
	nl.size = Vector2(CARD_W - 8, 18)
	nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nl.clip_text = true
	var nfont := nl.get_theme_font(&"font")
	var nsz := T.fs(13)
	while nsz > 10 and nfont.get_string_size(d.name, HORIZONTAL_ALIGNMENT_LEFT, -1, nsz).x > CARD_W - 10:
		nsz -= 1
	nl.add_theme_font_size_override(&"font_size", nsz)
	b.add_child(nl)
	var st := T.label("", 11, T.TEAL, "tech")
	st.name = "State"
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st.position = Vector2(4, 126)
	st.size = Vector2(CARD_W - 8, 16)
	st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(st)
	b.set_meta(&"color", col)
	b.draw.connect(_draw_card.bind(b, id))
	b.pressed.connect(choose.bind(id))
	return b


func _style_card(b: Button, col: Color) -> void:
	var face := T.PANEL_RAISED.lightened(0.02)
	face.a = 1.0
	var a := func(al: float) -> Color: return Color(col.r, col.g, col.b, al)
	var n := SURF.plate(face, T.LINE_BRIGHT.darkened(0.2), {"cut": 8, "diag": true, "shadow": 0.6, "margin": 0})
	var h := SURF.plate(face.lerp(col, 0.07), a.call(0.75), {"cut": 8, "diag": true, "glow": a.call(0.18), "outer_glow": a.call(0.16), "shadow": 0.65, "margin": 0})
	var p := SURF.plate(face.lerp(col, 0.14), col, {"cut": 8, "diag": true, "glow": a.call(0.26), "outer_glow": a.call(0.22), "brackets": col.lightened(0.4), "bar": a.call(0.95), "shadow": 0.5, "margin": 0})
	b.add_theme_stylebox_override(&"normal", n)
	b.add_theme_stylebox_override(&"hover", h)
	b.add_theme_stylebox_override(&"pressed", p)
	b.add_theme_stylebox_override(&"hover_pressed", p)
	b.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())


# Cooldown ring around the icon and a lock badge.
func _draw_card(b: Button, id: String) -> void:
	var col: Color = b.get_meta(&"color")
	var c := Vector2(CARD_W / 2.0, 54)
	var cd: int = _abilities.get_cooldown_remaining(id)
	if cd > 0:
		var total := maxi(1, _abilities.get_cooldown_hours(id))
		var frac := clampf(float(cd) / float(total), 0.0, 1.0)
		b.draw_arc(c, 48, 0, TAU, 56, Color(0, 0, 0, 0.55), 4.0)
		b.draw_arc(c, 48, -PI / 2.0, -PI / 2.0 + TAU * frac, 56, Color(col.r, col.g, col.b, 0.9), 3.0, true)
	if not _abilities.is_unlocked(id):
		var p := Vector2(CARD_W - 22, 12)
		b.draw_rect(Rect2(p, Vector2(12, 9)), T.TEXT_MUTED)
		b.draw_arc(p + Vector2(6, 0), 4.0, PI, TAU, 10, T.TEXT_MUTED, 2.0)


## Points the selector (and Activate button) at an ability.
func choose(id: String) -> void:
	if selector and selector.has_method("choose"):
		selector.choose(id)
	elif button:
		button.ability_id = id
	refresh()


# ---- Live state -------------------------------------------------------------------

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_accum += delta
	if _accum < 0.2:
		return
	_accum = 0.0
	if _listed_ids() != _listed:
		_rebuild_cards()
		return
	refresh()


## Re-reads every card's state and the details.
func refresh() -> void:
	if _abilities == null:
		return
	var cur: String = String(button.ability_id) if button else ""
	for id in cards:
		var b: Button = cards[id]
		var st: Label = b.get_node(^"State")
		var ic = b.get_node(^"Icon")
		var info := _state_of(id)
		st.text = info[0]
		st.add_theme_color_override(&"font_color", info[1])
		ic.locked = 0.0 if info[2] else 0.85
		ic.glow = 0.6 if id == cur else 0.0
		b.button_pressed = id == cur
		b.queue_redraw()
	for gid in tabs:
		var t: Button = tabs[gid]
		var g: Dictionary = t.get_meta(&"group")
		var ready := 0
		var shown := 0
		for aid in g.abilities:
			if _listed.has(aid):
				shown += 1
				if _state_of(String(aid))[0] == "READY":
					ready += 1
		(t.get_node(^"Count") as Label).text = "%d READY  ·  %d" % [ready, shown]
	_refresh_detail(cur)


## [label, colour, available] for a card.
func _state_of(id: String) -> Array:
	if not _abilities.is_unlocked(id):
		return ["LOCKED", T.TEXT_MUTED, false]
	var cd: int = _abilities.get_cooldown_remaining(id)
	if cd > 0:
		return ["%d H" % cd, T.AMBER, true]
	var short := _missing_resource(id)
	if short != "":
		return ["NEED " + short.to_upper(), T.RED, true]
	return ["READY", T.TEAL, true]


func _missing_resource(id: String) -> String:
	if _player == null:
		return ""
	var st = _player.get_state()
	var costs: Dictionary = _abilities.get_costs(id)
	for r in costs:
		if float(costs[r]) > 0.0 and float(st.get(r)) < float(costs[r]):
			return String(r)
	return ""


func _refresh_detail(id: String) -> void:
	var d = _abilities.get_definition(id) if id != "" else null
	_detail.visible = d != null
	if d == null:
		return
	var col := color_of(_group_color(id))
	if _shown_ability != id:
		_shown_ability = id
		_d_icon.texture = ICON.icon_for("ability", id)
		_d_name.text = d.name
		_d_desc.text = describe(id) if describe(id) != "" else d.get_target_description()
		_d_target.text = target_text(d)
		_build_costs(id, d)
	_d_icon.tint = col
	var grp := group_of(id)
	_d_meta.text = "TIER %d  ·  %s" % [d.tier, (grp if grp != "other" else "other").to_upper()]
	_d_meta.add_theme_color_override(&"font_color", col)
	var info := _state_of(id)
	var text: String = info[0]
	if text == "LOCKED":
		text = "LOCKED  ·  " + _unlock_text(d)
	elif text.ends_with(" H"):
		text = "COOLING DOWN  ·  ready in " + text.to_lower().replace(" h", " h")
	elif text == "READY":
		text = "READY"
	_d_state.text = text
	_d_state.add_theme_color_override(&"font_color", info[1])
	_d_icon.locked = 0.0 if info[2] else 0.85
	_diagram.tooltip_text = _d_target.text
	_diagram.queue_redraw()
	if target_selector:
		target_selector.visible = d.targets_ability()


func _group_color(id: String) -> String:
	for g in groups:
		if (g.abilities as Array).has(id):
			return String(g.color)
	return "CYAN"


func _unlock_text(d) -> String:
	if d.required_upgrade != "":
		var up := get_node_or_null(^"/root/Upgrades")
		var ud = up.get_definition(d.required_upgrade) if up else null
		return "research %s in the AI Lab" % (ud.name if ud else d.required_upgrade)
	if d.required_unlock != "":
		return "needs a research unlock"
	return "not available yet"


## Where the player aims an ability, in plain words.
static func target_text(d) -> String:
	match String(d.target_type):
		"selected_sector":
			return "◎  TARGET: one sector. Select a country on the World map, then click a sector tile above."
		"selected_sectors":
			return "◎  TARGET: several sectors. Select a country, then Ctrl-click sector tiles above."
		"selected_country":
			return "◎  TARGET: a country. Select it on the World map."
		"random_sector":
			return "◎  TARGET: a country (a random sector is hit). Select it on the World map."
		"ability":
			return "◎  TARGET: one of your abilities that is cooling down. Choose it below."
	return "◎  NO TARGET NEEDED: acts on your AI or the whole world."


func _build_costs(id: String, d) -> void:
	for c in _d_costs.get_children():
		c.queue_free()
	var costs: Dictionary = _abilities.get_costs(id)
	var chips := []
	for r in ["data", "compute", "energy"]:
		if float(costs.get(r, 0.0)) > 0.0:
			chips.append([r.capitalize(), "%d" % roundi(float(costs[r])), T.CYAN_SOFT])
	if d.exposure_cost > 0.0:
		chips.append(["Exposure", "+%d%%" % roundi(d.exposure_cost), T.AMBER])
	if d.cooldown > 0:
		chips.append(["Cooldown", "%d h" % d.cooldown, T.TEXT_DIM])
	if chips.is_empty():
		chips.append(["Cost", "free", T.TEAL])
	for ch in chips:
		_d_costs.add_child(_chip(ch[0], ch[1], ch[2]))


func _chip(label: String, value: String, col: Color) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size = Vector2(70, 0)
	var face := T.PANEL_SUNKEN
	face.a = 1.0
	p.add_theme_stylebox_override(&"panel", SURF.plate(face, T.LINE, {"cut": 4, "slice": 6, "state": "sunken", "shadow": 0.0, "margin": 6}))
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := T.label(label.to_upper(), 10, T.TEXT_DIM, "tech")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var val := T.label(value, 16, col, "mono_bold")
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	v.add_child(val)
	p.add_child(v)
	return p


# ---- Layout ---------------------------------------------------------------------

func _relayout() -> void:
	var w := size.x
	var h := size.y
	var top := 44.0
	var inner_h := h - top - 14.0
	_tab_box.position = Vector2(16, top)
	_tab_box.size = Vector2(RAIL_W, inner_h)
	var cols := 5 if w >= 1300 else 4
	_card_grid.columns = cols
	_card_grid.position = Vector2(CARDS_X, top)
	var cards_w := cols * CARD_W + (cols - 1) * GAP
	var log_w := LOG_W if w >= 1380 else 0.0
	var dx := CARDS_X + cards_w + 24.0
	var dw := w - dx - (log_w + 30.0 if log_w > 0.0 else 16.0)
	_detail.position = Vector2(dx, top)
	_detail.size = Vector2(dw, inner_h)
	_d_name.size.x = dw - 96
	_d_state.size = Vector2(dw - 96, 0)
	_d_meta.size.x = dw - 96
	_d_desc.size = Vector2(dw, 0)
	_d_desc.reset_size()
	_d_desc.size.x = dw
	_d_target.position = Vector2(0, 92 + maxf(_d_desc.get_minimum_size().y, 22) + 6)
	_d_target.size = Vector2(dw, 0)
	_diagram.position = _d_target.position
	_diagram.size = Vector2(dw, 58)
	_d_costs.position = Vector2(0, inner_h - 104)
	# the Activate button and the target chooser sit under the details
	var origin := position
	if button:
		button.set_anchors_preset(Control.PRESET_TOP_LEFT)
		button.position = origin + Vector2(dx, top + inner_h - 48)
		button.size = Vector2(dw, 46)
	if target_selector:
		target_selector.set_anchors_preset(Control.PRESET_TOP_LEFT)
		target_selector.position = origin + Vector2(dx, top + inner_h - 146)
		target_selector.size = Vector2(dw, 34)
	_log_caption.visible = log_w > 0.0
	_log_caption.position = Vector2(w - log_w - 14, 14)
	if history:
		history.visible = log_w > 0.0
		history.set_anchors_preset(Control.PRESET_TOP_LEFT)
		history.position = origin + Vector2(w - log_w - 14, top)
		history.size = Vector2(log_w, inner_h)
	queue_redraw()


func _draw() -> void:
	var face := T.PANEL
	draw_style_box(SURF.plate(face, T.LINE, {"cut": T.CUT, "bevel": 0.7, "brackets": T.CYAN_DIM.lightened(0.2), "shadow": 0.5, "margin": 0}), Rect2(Vector2.ZERO, size))
	# column separators
	var top := 44.0
	var cols := _card_grid.columns
	var x1 := CARDS_X + cols * CARD_W + (cols - 1) * GAP + 12.0
	draw_line(Vector2(CARDS_X - 10, top), Vector2(CARDS_X - 10, size.y - 14), Color(T.LINE.r, T.LINE.g, T.LINE.b, 0.8), 1.0)
	draw_line(Vector2(x1, top), Vector2(x1, size.y - 14), Color(T.LINE.r, T.LINE.g, T.LINE.b, 0.8), 1.0)
	if history and history.visible:
		var x2 := size.x - LOG_W - 24.0
		draw_line(Vector2(x2, top), Vector2(x2, size.y - 14), Color(T.LINE.r, T.LINE.g, T.LINE.b, 0.8), 1.0)


# ---- Target diagram ------------------------------------------------------------

const GLYPHS := preload("res://scripts/ui/design/ui_glyphs.gd")


## The steps an ability needs: [[glyph, caption, satisfied], ...].
func target_steps(d) -> Array:
	var map: Control = button.get("map") if button else null
	var sectors: Control = button.get("sectors") if button else null
	var has_country: bool = map != null and String(map.selected_region_id) != ""
	var has_sector: bool = sectors != null and sectors.get("selected_sector_id") != null and String(sectors.selected_sector_id) != ""
	var multi: bool = sectors != null and sectors.get("selected_sector_ids") != null and not (sectors.selected_sector_ids as Array).is_empty()
	match String(d.target_type):
		"selected_sector":
			return [["international_cooperation", "COUNTRY", has_country], ["infrastructure_health", "SECTOR", has_sector]]
		"selected_sectors":
			return [["international_cooperation", "COUNTRY", has_country], ["infrastructure_health", "SECTORS · CTRL", multi]]
		"selected_country":
			return [["international_cooperation", "COUNTRY", has_country]]
		"random_sector":
			return [["international_cooperation", "COUNTRY", has_country], ["crisis", "RANDOM SECTOR", has_country]]
		"ability":
			var ok: bool = target_selector != null and target_selector.has_method("get_target_id") and String(target_selector.get_target_id()) != ""
			return [["clock", "ABILITY ON COOLDOWN", ok]]
	return [["ai_influence", "NO TARGET NEEDED", true]]


func _draw_diagram() -> void:
	var d = _abilities.get_definition(String(button.ability_id)) if button and _abilities else null
	if d == null:
		return
	var steps := target_steps(d)
	var x := 0.0
	var tech := T.font("tech")
	for i in steps.size():
		var st: Array = steps[i]
		var ok: bool = st[2]
		var col := T.TEAL if ok else T.CYAN_SOFT
		var c := Vector2(x + 22, 22)
		_diagram.draw_circle(c, 20, Color(col.r, col.g, col.b, 0.14 if ok else 0.06))
		_diagram.draw_arc(c, 20, 0, TAU, 32, Color(col.r, col.g, col.b, 0.9 if ok else 0.45), 1.8, true)
		GLYPHS.draw(_diagram, st[0], c, 10.0, col, 1.7)
		if ok:
			var b := c + Vector2(14, 14)
			_diagram.draw_circle(b, 7, T.BG_DEEP)
			_diagram.draw_polyline(PackedVector2Array([b + Vector2(-3.5, 0), b + Vector2(-1, 2.6), b + Vector2(3.6, -2.6)]), T.TEAL, 1.8, true)
		var cap: String = st[1]
		var tw := tech.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, T.fs(11)).x
		_diagram.draw_string(tech, Vector2(c.x - tw / 2.0, 56), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, T.fs(11), Color(col.r, col.g, col.b, 0.95 if ok else 0.7))
		x += maxf(60.0, tw + 22.0)
		if i < steps.size() - 1:
			var a := Vector2(x - 4, 22)
			_diagram.draw_line(a, a + Vector2(26, 0), T.CYAN_DIM.lightened(0.3), 2.0, true)
			_diagram.draw_colored_polygon(PackedVector2Array([a + Vector2(30, 0), a + Vector2(22, -5), a + Vector2(22, 5)]), T.CYAN_DIM.lightened(0.3))
			x += 40.0
