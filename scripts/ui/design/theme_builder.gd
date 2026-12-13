extends RefCounted
## Builds the interface Theme from the design tokens (UiTokens) and the
## tactile surfaces (UiSurfaces). Used at start-up and whenever the colour
## scheme changes (UiSettings), and by tools/build_theme.gd to write
## themes/extinction_theme.tres for the editor. Every type variation the
## scenes use keeps its name, so the whole game takes the new look at once.

const T := preload("res://scripts/ui/design/ui_tokens.gd")
const S := preload("res://scripts/ui/design/ui_surfaces.gd")

var th := Theme.new()


## A fresh Theme for the palette currently loaded in UiTokens.
static func make() -> Theme:
	var b = load("res://scripts/ui/design/theme_builder.gd").new()
	b.build()
	return b.th


func c(type: String, name: String, col: Color) -> void:
	th.set_color(name, type, col)


func k(type: String, name: String, v: int) -> void:
	th.set_constant(name, type, v)


func f(type: String, kind: String, size: int = -1) -> void:
	th.set_font("font", type, T.font(kind))
	if size > 0:
		th.set_font_size("font_size", type, T.fs(size))


func s(type: String, name: String, sb: StyleBox) -> void:
	th.set_stylebox(name, type, sb)


func variation(name: String, base: String) -> void:
	th.set_type_variation(name, base)


func build() -> void:
	th.default_font = T.font("ui")
	th.default_font_size = T.fs(T.SIZE_BODY)
	_buttons()
	_labels()
	_panels()
	_inputs()
	_lists_and_menus()
	_ranges()
	_tabs()
	_misc()
	_palette()


# ---- Buttons -------------------------------------------------------------------

func _button_styles(type: String, accent: Color, cut: int = T.CUT, margin_h: int = 16, margin_v: int = 8) -> void:
	var a := func(al: float) -> Color: return Color(accent.r, accent.g, accent.b, al)
	var face := T.PANEL_RAISED.lightened(0.04)
	face.a = 1.0
	var normal := S.plate(face, T.LINE_BRIGHT.darkened(0.15), {"cut": cut, "diag": true, "shadow": 0.55, "margin": 0})
	var hover := S.plate(face.lerp(accent, 0.10), a.call(0.85), {"cut": cut, "diag": true, "glow": a.call(0.22), "outer_glow": a.call(0.18), "brackets": accent.lightened(0.3), "shadow": 0.6, "margin": 0})
	var pressed := S.plate(face.lerp(accent, 0.16), accent, {"cut": cut, "diag": true, "state": "pressed", "glow": a.call(0.16), "bar": a.call(0.95), "brackets": accent.lightened(0.4), "shadow": 0.2, "margin": 0})
	var disabled := S.plate(Color(T.PANEL.r, T.PANEL.g, T.PANEL.b, 0.75), Color(T.LINE.r, T.LINE.g, T.LINE.b, 0.6), {"cut": cut, "diag": true, "state": "flat", "shadow": 0.15, "margin": 0})
	var focus := StyleBoxEmpty.new()
	for sb in [normal, hover, pressed, disabled, focus]:
		sb.content_margin_left = margin_h
		sb.content_margin_right = margin_h
		sb.content_margin_top = margin_v
		sb.content_margin_bottom = margin_v
	s(type, "normal", normal)
	s(type, "hover", hover)
	s(type, "pressed", pressed)
	s(type, "hover_pressed", pressed)
	s(type, "disabled", disabled)
	s(type, "focus", focus)
	c(type, "font_color", T.TEXT)
	c(type, "font_hover_color", T.TEXT_BRIGHT)
	c(type, "font_pressed_color", accent.lightened(0.35))
	c(type, "font_hover_pressed_color", accent.lightened(0.45))
	c(type, "font_focus_color", T.TEXT_BRIGHT)
	c(type, "font_disabled_color", T.TEXT_MUTED)
	c(type, "font_outline_color", Color(0, 0, 0, 0.55))
	c(type, "icon_normal_color", T.TEXT)
	c(type, "icon_hover_color", accent)
	c(type, "icon_pressed_color", accent)


func _buttons() -> void:
	_button_styles("Button", T.CYAN)
	f("Button", "ui_bold", 16)
	k("Button", "outline_size", 0)
	# Header buttons: compact, square-ish.
	variation("HeaderButton", "Button")
	_button_styles("HeaderButton", T.CYAN, T.CUT_SMALL, 8, 3)
	f("HeaderButton", "ui_bold", 14)
	# Developer tools: amber, only visible in developer mode.
	variation("DebugButton", "Button")
	_button_styles("DebugButton", T.AMBER, T.CUT_SMALL, 10, 4)
	f("DebugButton", "mono", 12)
	c("DebugButton", "font_color", T.AMBER)
	# Large menu buttons (main menu, end screen).
	variation("BigButton", "Button")
	_button_styles("BigButton", T.CYAN, T.CUT, 28, 14)
	f("BigButton", "display", 17)
	# Danger buttons (abandon, delete).
	variation("DangerButton", "Button")
	_button_styles("DangerButton", T.RED)
	f("DangerButton", "ui_bold", 16)
	# Navigation tabs at the bottom.
	variation("NavButton", "Button")
	_button_styles("NavButton", T.CYAN, T.CUT, 18, 10)
	f("NavButton", "display", 15)
	# Check boxes and buttons.
	f("CheckBox", "ui", 16)
	c("CheckBox", "font_color", T.TEXT)
	c("CheckBox", "font_hover_color", T.TEXT_BRIGHT)
	c("CheckBox", "font_pressed_color", T.TEXT_BRIGHT)
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var e := StyleBoxEmpty.new()
		e.set_content_margin_all(4)
		s("CheckBox", st, e)
	th.set_icon("checked", "CheckBox", _check_icon(true))
	th.set_icon("unchecked", "CheckBox", _check_icon(false))
	k("CheckBox", "h_separation", 10)


func _check_icon(on: bool) -> ImageTexture:
	var n := 18
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var edge := T.CYAN if on else T.LINE_BRIGHT
	for i in n:
		for j in n:
			var border := i == 0 or j == 0 or i == n - 1 or j == n - 1
			var cut := i + j < 3 or (n - 1 - i) + (n - 1 - j) < 3
			if cut:
				continue
			if border:
				img.set_pixel(i, j, edge)
			elif on and i > 3 and j > 3 and i < n - 4 and j < n - 4:
				img.set_pixel(i, j, T.CYAN)
			else:
				img.set_pixel(i, j, T.PANEL_SUNKEN)
	return ImageTexture.create_from_image(img)


# ---- Labels --------------------------------------------------------------------

func _label(name: String, color: Color, kind: String, size: int) -> void:
	variation(name, "Label")
	c(name, "font_color", color)
	f(name, kind, size)


func _labels() -> void:
	c("Label", "font_color", T.TEXT)
	c("Label", "font_shadow_color", Color(0, 0, 0, 0))
	_label("TitleLabel", T.CYAN, "display_bold", 15)
	k("TitleLabel", "outline_size", 0)
	_label("HeaderClock", T.TEXT_BRIGHT, "mono", 15)
	_label("DebugLabel", T.TEXT_MUTED, "mono", 12)
	_label("DebugTitle", T.AMBER, "mono", 13)
	_label("ResourceName", T.TEXT_DIM, "ui_bold", 12)
	_label("ResourceValue", T.TEXT_BRIGHT, "mono_bold", 17)
	_label("ResourceValueInfluence", T.VIOLET, "mono_bold", 17)
	_label("ResourceValueWarning", T.RED, "mono_bold", 17)
	_label("AttributeName", T.TEXT_DIM, "ui", 15)
	_label("AttributeValue", T.TEXT_BRIGHT, "mono", 14)
	_label("InfoEmpty", T.TEXT_MUTED, "ui", 16)
	_label("InfoTitle", T.TEXT_BRIGHT, "display_bold", 20)
	_label("PlaceholderLabel", T.TEXT_MUTED, "ui_bold", 20)
	_label("PromptTitle", T.CYAN_SOFT, "display_bold", 18)
	_label("PromptText", T.TEXT, "ui", 16)
	_label("TerminalText", T.TEXT, "mono", 14)
	_label("WarningText", T.AMBER, "mono", 15)
	_label("CriticalText", T.RED, "mono", 15)
	_label("CaptionLabel", T.CYAN_DIM.lightened(0.35), "display", 12)
	_label("HeroTitle", T.TEXT_BRIGHT, "display_bold", 64)
	_label("SectionTitle", T.TEXT_BRIGHT, "display_bold", 22)
	_label("ValueLabel", T.TEXT_BRIGHT, "mono_bold", 18)
	_label("MutedLabel", T.TEXT_MUTED, "ui", 14)
	# Tooltips
	f("TooltipLabel", "ui_medium", 15)
	c("TooltipLabel", "font_color", T.TEXT)
	var tip_fill := T.PANEL_RAISED
	tip_fill.a = 0.99
	s("TooltipPanel", "panel", S.plate(tip_fill, T.CYAN_DIM, {"cut": T.CUT_SMALL, "brackets": T.CYAN, "shadow": 0.7, "margin": 10}))
	# Rich text (terminal feed, reports)
	th.set_font("normal_font", "RichTextLabel", T.font("mono"))
	th.set_font("bold_font", "RichTextLabel", T.font("mono_bold"))
	th.set_font_size("normal_font_size", "RichTextLabel", T.fs(14))
	th.set_font_size("bold_font_size", "RichTextLabel", T.fs(14))
	c("RichTextLabel", "default_color", T.TEXT)
	c("RichTextLabel", "selection_color", Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.25))
	k("RichTextLabel", "line_separation", 3)


# ---- Panels --------------------------------------------------------------------

func _panel(name: String, base: String, sb: StyleBox) -> void:
	if name != base:
		variation(name, base)
	s(name, "panel", sb)


func _panels() -> void:
	var main := S.plate(T.PANEL, T.LINE, {"cut": T.CUT, "bevel": 0.7, "brackets": Color(T.CYAN_DIM.r, T.CYAN_DIM.g, T.CYAN_DIM.b, 0.95).lightened(0.15), "shadow": 0.5, "margin": T.PAD})
	_panel("Panel", "Panel", main)
	_panel("PanelContainer", "PanelContainer", main)
	var bg := StyleBoxFlat.new()
	bg.bg_color = T.BG
	_panel("BackgroundPanel", "Panel", bg)
	var header := StyleBoxFlat.new()
	header.bg_color = Color(T.BG_DEEP.r, T.BG_DEEP.g, T.BG_DEEP.b, 0.96)
	header.border_color = T.LINE
	header.border_width_bottom = 1
	_panel("HeaderPanel", "Panel", header)
	var rbar := StyleBoxFlat.new()
	rbar.bg_color = Color(T.BG.r, T.BG.g, T.BG.b, 0.92)
	rbar.border_color = Color(T.CYAN_DIM.r, T.CYAN_DIM.g, T.CYAN_DIM.b, 0.55)
	rbar.border_width_bottom = 1
	_panel("ResourceBarPanel", "Panel", rbar)
	_panel("TerminalPanel", "Panel", S.plate(T.PANEL_SUNKEN, T.LINE, {"cut": T.CUT, "state": "sunken", "shadow": 0.0, "margin": 10}))
	_panel("WarningPanel", "Panel", T.box(Color(T.AMBER_DIM.r, T.AMBER_DIM.g, T.AMBER_DIM.b, 0.92), T.AMBER, 1, T.CUT_SMALL, 10, 0.4))
	_panel("CriticalPanel", "Panel", T.box(Color(T.RED_DIM.r, T.RED_DIM.g, T.RED_DIM.b, 0.94), T.RED, 1, T.CUT_SMALL, 10, 0.45))
	var prompt_fill := T.PANEL_RAISED
	prompt_fill.a = 1.0
	_panel("PromptPanel", "PanelContainer", S.plate(prompt_fill, T.CYAN_DIM, {"cut": T.CUT, "bevel": 0.8, "brackets": T.CYAN, "top_bar": Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.7), "shadow": 0.75, "margin": 22}))
	_panel("DebugPanel", "PanelContainer", T.box(Color(0.06, 0.05, 0.03, 0.97), T.AMBER, 1, T.CUT_SMALL, 12, 0.5))
	_panel("CardPanel", "PanelContainer", S.plate(T.PANEL_RAISED, T.LINE_BRIGHT.darkened(0.2), {"cut": T.CUT, "shadow": 0.55, "margin": 16}))
	_panel("CardPanelActive", "PanelContainer", S.plate(T.PANEL_RAISED.lerp(T.CYAN, 0.08), T.CYAN, {"cut": T.CUT, "glow": Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.2), "brackets": T.CYAN_SOFT, "shadow": 0.6, "margin": 16}))
	var modal_fill := T.PANEL_RAISED
	modal_fill.a = 1.0
	_panel("ModalPanel", "PanelContainer", S.plate(modal_fill, T.CYAN_DIM, {"cut": T.CUT, "brackets": T.CYAN, "top_bar": Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.7), "shadow": 0.8, "margin": 26}))
	variation("HeaderButtonRow", "HBoxContainer")
	k("HeaderButtonRow", "separation", 4)
	variation("NavBar", "HBoxContainer")
	k("NavBar", "separation", 10)


# ---- Inputs --------------------------------------------------------------------

func _inputs() -> void:
	var n := S.plate(T.PANEL_SUNKEN, T.LINE, {"cut": T.CUT_SMALL, "state": "sunken", "shadow": 0.0, "margin": 8})
	n.content_margin_left = 12
	var fo := S.plate(T.PANEL_SUNKEN, T.CYAN, {"cut": T.CUT_SMALL, "state": "sunken", "glow": Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.14), "shadow": 0.0, "margin": 8})
	fo.content_margin_left = 12
	s("LineEdit", "normal", n)
	s("LineEdit", "focus", fo)
	s("LineEdit", "read_only", n)
	f("LineEdit", "ui_medium", 15)
	c("LineEdit", "font_color", T.TEXT_BRIGHT)
	c("LineEdit", "font_placeholder_color", T.TEXT_MUTED)
	c("LineEdit", "caret_color", T.CYAN)
	c("LineEdit", "selection_color", Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.3))
	c("LineEdit", "clear_button_color", T.TEXT_DIM)
	c("LineEdit", "clear_button_color_pressed", T.CYAN)
	# OptionButton (dropdowns) share the button look with an arrow.
	_button_styles("OptionButton", T.CYAN, T.CUT_SMALL, 12, 6)
	f("OptionButton", "ui_bold", 15)
	k("OptionButton", "arrow_margin", 10)


# ---- Lists and menus -----------------------------------------------------------

func _lists_and_menus() -> void:
	s("ItemList", "panel", T.box(T.PANEL_SUNKEN, T.LINE, 1, T.CUT_SMALL, 6))
	var sel := T.box(Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.14), Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.6), 1, 3, 4)
	for st in ["selected", "selected_focus", "cursor", "cursor_unfocused", "hovered"]:
		s("ItemList", st, sel)
	s("ItemList", "focus", StyleBoxEmpty.new())
	f("ItemList", "ui_medium", 15)
	c("ItemList", "font_color", T.TEXT)
	c("ItemList", "font_hovered_color", T.TEXT_BRIGHT)
	c("ItemList", "font_selected_color", T.CYAN_SOFT)
	c("ItemList", "guide_color", Color(0, 0, 0, 0))
	k("ItemList", "v_separation", 6)
	var pm := T.PANEL_RAISED
	pm.a = 1.0
	s("PopupMenu", "panel", S.plate(pm, T.CYAN_DIM, {"cut": T.CUT_SMALL, "brackets": T.CYAN, "shadow": 0.7, "margin": 6}))
	s("PopupMenu", "hover", T.box(Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.16), Color(0, 0, 0, 0), 0, 2, 4))
	f("PopupMenu", "ui_medium", 15)
	c("PopupMenu", "font_color", T.TEXT)
	c("PopupMenu", "font_hover_color", T.TEXT_BRIGHT)
	k("PopupMenu", "v_separation", 8)
	s("PopupPanel", "panel", T.box(T.PANEL_RAISED, T.CYAN_DIM, 1, T.CUT_SMALL, 10, 0.6))


# ---- Ranges: bars, sliders, scrollbars ------------------------------------------

func _ranges() -> void:
	var bg := S.plate(T.PANEL_SUNKEN, T.LINE, {"cut": 2, "slice": 4, "state": "sunken", "shadow": 0.0, "margin": 0})
	var fill := S.plate(T.CYAN, T.CYAN.lightened(0.3), {"cut": 2, "slice": 4, "bevel": 0.8, "shadow": 0.0, "margin": 0})
	s("ProgressBar", "background", bg)
	s("ProgressBar", "fill", fill)
	f("ProgressBar", "mono", 12)
	c("ProgressBar", "font_color", T.TEXT_BRIGHT)
	variation("AttributeBar", "ProgressBar")
	s("AttributeBar", "background", bg)
	s("AttributeBar", "fill", T.box(T.CYAN_DIM.lightened(0.2), Color(0, 0, 0, 0), 0, 2, 0))
	# Sliders: a thin track with a cut-corner grabber.
	var track := StyleBoxFlat.new()
	track.bg_color = T.LINE
	track.content_margin_top = 2
	track.content_margin_bottom = 2
	var track_fill := StyleBoxFlat.new()
	track_fill.bg_color = T.CYAN
	track_fill.content_margin_top = 2
	track_fill.content_margin_bottom = 2
	s("HSlider", "slider", track)
	s("HSlider", "grabber_area", track_fill)
	s("HSlider", "grabber_area_highlight", track_fill)
	th.set_icon("grabber", "HSlider", _grabber(T.CYAN_SOFT))
	th.set_icon("grabber_highlight", "HSlider", _grabber(Color.WHITE))
	# Scrollbars: thin, dim, brighten on hover.
	for t in ["VScrollBar", "HScrollBar"]:
		var sc := StyleBoxFlat.new()
		sc.bg_color = Color(0, 0, 0, 0)
		sc.set_content_margin_all(3)
		s(t, "scroll", sc)
		s(t, "scroll_focus", sc)
		var g := T.box(Color(T.LINE_BRIGHT.r, T.LINE_BRIGHT.g, T.LINE_BRIGHT.b, 0.8), Color(0, 0, 0, 0), 0, 2, 3)
		s(t, "grabber", g)
		s(t, "grabber_highlight", T.box(T.CYAN_DIM, Color(0, 0, 0, 0), 0, 2, 3))
		s(t, "grabber_pressed", T.box(T.CYAN, Color(0, 0, 0, 0), 0, 2, 3))


func _grabber(col: Color) -> ImageTexture:
	var img := Image.create(12, 20, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for x in 12:
		for y in 20:
			if (x + y < 3) or ((11 - x) + (19 - y) < 3):
				continue
			img.set_pixel(x, y, col if (x == 0 or y == 0 or x == 11 or y == 19) else Color(col.r, col.g, col.b, 0.35))
	return ImageTexture.create_from_image(img)


# ---- Tabs ----------------------------------------------------------------------

func _tabs() -> void:
	for t in ["TabBar", "TabContainer"]:
		var sel := T.underline(Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.07), T.CYAN, 2, 10)
		sel.content_margin_left = 9
		sel.content_margin_right = 9
		var un := T.underline(Color(0, 0, 0, 0), T.LINE, 1, 10)
		un.content_margin_left = 9
		un.content_margin_right = 9
		var hov := T.underline(Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.04), T.CYAN_DIM, 1, 10)
		hov.content_margin_left = 9
		hov.content_margin_right = 9
		s(t, "tab_selected", sel)
		s(t, "tab_unselected", un)
		s(t, "tab_hovered", hov)
		s(t, "tab_disabled", un)
		f(t, "ui_bold", 13)   # with the readability boost, six of the eight category tabs still fit
		c(t, "font_selected_color", T.CYAN_SOFT)
		c(t, "font_unselected_color", T.TEXT_DIM)
		c(t, "font_hovered_color", T.TEXT_BRIGHT)
	s("TabContainer", "panel", T.box(T.PANEL, T.LINE, 1, T.CUT, T.PAD))


# ---- Misc ----------------------------------------------------------------------

func _misc() -> void:
	var sep := StyleBoxLine.new()
	sep.color = T.LINE
	sep.thickness = 1
	s("HSeparator", "separator", sep)
	k("HSeparator", "separation", 12)
	var vsep := StyleBoxLine.new()
	vsep.color = T.LINE
	vsep.thickness = 1
	vsep.vertical = true
	s("VSeparator", "separator", vsep)
	k("VSeparator", "separation", 12)
	# World map colours (the map script reads these).
	c("WorldMap", "ocean", Color(0.012, 0.03, 0.045))
	c("WorldMap", "land", Color(0.06, 0.13, 0.16))
	c("WorldMap", "coast", Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.55))
	c("WorldMap", "grid", Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.06))
	c("WorldMap", "hover", Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.16))
	c("WorldMap", "selected", Color(T.CYAN.r, T.CYAN.g, T.CYAN.b, 0.30))
	c("WorldMap", "selected_border", T.CYAN_SOFT)
	k("WorldMap", "coast_width", 1)
	k("WorldMap", "selected_border_width", 2)


func _palette() -> void:
	c("Palette", "background", T.BG)
	c("Palette", "panel", T.PANEL)
	c("Palette", "terminal", T.PANEL_SUNKEN)
	c("Palette", "border", T.LINE)
	c("Palette", "text", T.TEXT)
	c("Palette", "muted_text", T.TEXT_MUTED)
	c("Palette", "terminal_green", T.CYAN)
	c("Palette", "accent", T.CYAN)
	c("Palette", "warning_amber", T.AMBER)
	c("Palette", "critical_red", T.RED)
	c("Palette", "influence", T.VIOLET)
	c("Palette", "positive", T.TEAL)
