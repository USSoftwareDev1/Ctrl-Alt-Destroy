class_name UiTokens
extends RefCounted
## The design language of EXTINCTION OS (Phase 23): one place for every colour,
## font, size and spacing value, plus small helpers for interface built in
## code. tools/build_theme.gd turns these tokens into
## themes/extinction_theme.tres, so the editor-built scenes and the code-built
## screens share exactly the same look.
##
## Direction: a cyan "classified command centre": restrained, precise, dark.
## Cyan is the only strong accent; amber means warning, red means critical,
## violet is reserved for the AI's influence. Corners are cut at 45° (a
## StyleBoxFlat with corner_detail 1), borders are thin and cool, depth comes
## from subtle gradients, shadows and a faint grid, never from neon.

# ---- Palette ------------------------------------------------------------------
# Static, not constant: the colour scheme (UiSchemes) replaces them at start-up
# and when the player picks another scheme. "CYAN" is the scheme's accent.
static var BG_DEEP := Color(0.016, 0.027, 0.039)        # behind everything
static var BG := Color(0.027, 0.043, 0.059)             # screen background
static var PANEL := Color(0.035, 0.059, 0.078, 0.94)    # panels
static var PANEL_RAISED := Color(0.051, 0.082, 0.106, 0.97)
static var PANEL_SUNKEN := Color(0.018, 0.032, 0.044, 0.96)  # terminal, inputs
static var LINE := Color(0.106, 0.18, 0.22)             # dim borders
static var LINE_BRIGHT := Color(0.18, 0.31, 0.37)       # hovered borders
static var CYAN := Color(0.24, 0.86, 0.95)              # the accent
static var CYAN_SOFT := Color(0.62, 0.93, 0.98)         # highlighted text
static var CYAN_DIM := Color(0.12, 0.42, 0.48)          # quiet accent lines
static var CYAN_GLOW := Color(0.24, 0.86, 0.95, 0.22)   # glows and fills
static var TEAL := Color(0.16, 0.76, 0.66)              # positive / growth
static var TEXT := Color(0.78, 0.85, 0.89)              # body text
static var TEXT_BRIGHT := Color(0.93, 0.97, 0.99)       # values, titles
static var TEXT_DIM := Color(0.5, 0.6, 0.66)            # labels
static var TEXT_MUTED := Color(0.3, 0.38, 0.43)         # hints, disabled
static var AMBER := Color(1.0, 0.71, 0.28)              # warning
static var AMBER_DIM := Color(0.35, 0.24, 0.08)
static var RED := Color(1.0, 0.33, 0.37)                # critical / danger
static var RED_DIM := Color(0.33, 0.07, 0.09)
static var VIOLET := Color(0.66, 0.55, 1.0)             # AI influence

# ---- Typography -----------------------------------------------------------------
# Type (Phase 23, font pass): Audiowide for headings, names, tabs and
# buttons; Oxanium for body text, labels and numbers; JetBrains Mono for the
# terminal; Orbitron Black stays the CTRL-ALT-DESTROY logo ("logo").
const FONT_UI := "res://fonts/Oxanium[wght].ttf"
const FONT_UI_MEDIUM := "res://fonts/Oxanium[wght].ttf"
const FONT_UI_BOLD := "res://fonts/Oxanium[wght].ttf"
const FONT_DISPLAY := "res://fonts/Audiowide-Regular.ttf"
const FONT_LOGO := "res://fonts/Orbitron[wght].ttf"
const FONT_MONO := "res://fonts/JetBrainsMono[wght].ttf"
const FONT_TECH := "res://fonts/Oxanium[wght].ttf"
const SIZE_SMALL := 13
const SIZE_BODY := 16
const SIZE_LABEL := 14
const SIZE_VALUE := 17
const SIZE_TITLE := 20
const SIZE_HEADING := 28
const SIZE_HERO := 64

# ---- Spacing and shape ---------------------------------------------------------
const PAD := 12
const PAD_SMALL := 6
const PAD_LARGE := 20
const CUT := 7          # the 45° corner cut
const CUT_SMALL := 4
const BORDER := 1

## OpenType tag 'wght' as an int, for variable fonts.
const WGHT := 2003265652

static var _fonts := {}
## Id of the colour scheme the palette currently holds.
static var scheme := "cyan"


## Loads a colour scheme (UiSchemes id) into the palette. Unknown ids fall
## back to the default scheme.
static func apply_scheme(id: String) -> void:
	var schemes := preload("res://scripts/ui/design/ui_schemes.gd")
	var sc: Dictionary = schemes.get_scheme(id)
	scheme = id if schemes.SCHEMES.has(id) else schemes.DEFAULT
	for k in sc.colors:
		var v: Color = sc.colors[k]
		match String(k):
			"BG_DEEP": BG_DEEP = v
			"BG": BG = v
			"PANEL": PANEL = v
			"PANEL_RAISED": PANEL_RAISED = v
			"PANEL_SUNKEN": PANEL_SUNKEN = v
			"LINE": LINE = v
			"LINE_BRIGHT": LINE_BRIGHT = v
			"CYAN": CYAN = v
			"CYAN_SOFT": CYAN_SOFT = v
			"CYAN_DIM": CYAN_DIM = v
			"CYAN_GLOW": CYAN_GLOW = v
			"TEAL": TEAL = v
			"TEXT": TEXT = v
			"TEXT_BRIGHT": TEXT_BRIGHT = v
			"TEXT_DIM": TEXT_DIM = v
			"TEXT_MUTED": TEXT_MUTED = v
			"AMBER": AMBER = v
			"AMBER_DIM": AMBER_DIM = v
			"RED": RED = v
			"RED_DIM": RED_DIM = v
			"VIOLET": VIOLET = v


## Colour of the accent with another alpha.
static func accent(alpha: float = 1.0) -> Color:
	return Color(CYAN.r, CYAN.g, CYAN.b, alpha)


## A font by role: "ui", "ui_medium", "ui_bold", "display", "display_bold",
## "mono", "mono_bold", "tech". Variable fonts get their weight here.
static func font(kind: String = "ui") -> Font:
	if _fonts.has(kind):
		return _fonts[kind]
	# readability pass: every face one weight heavier, thin faces emboldened
	var f: Font
	match kind:
		"ui_medium": f = _weighted(FONT_UI, 600)
		"ui_bold": f = _weighted(FONT_UI_BOLD, 800)
		"display", "display_bold":
			# Audiowide has one weight; the bold role is gently emboldened
			f = _bolder(load(FONT_DISPLAY), 0.4 if kind == "display_bold" else 0.0)
		"logo":
			var lv := FontVariation.new()
			lv.base_font = load(FONT_LOGO)
			lv.variation_opentype = {WGHT: 900}
			f = lv
		"mono", "mono_bold":
			var v := FontVariation.new()
			v.base_font = load(FONT_MONO)
			v.variation_opentype = {WGHT: 800 if kind == "mono_bold" else 600}
			f = v
		"tech":
			# small caps labels: Oxanium with a touch of tracking
			var tv: FontVariation = _weighted(FONT_TECH, 700)
			tv.spacing_glyph = 1
			f = tv
		_: f = _weighted(FONT_UI, 700)
	_fonts[kind] = f
	return f


## Every text size in the interface is this many points larger than the
## number written in code (readability pass). Use fs() for literal sizes.
const TEXT_BOOST := 2


## A literal font size with the readability boost applied.
static func fs(size: int) -> int:
	return size + TEXT_BOOST


static func _weighted(path: String, wght: int) -> FontVariation:
	var v := FontVariation.new()
	v.base_font = load(path)
	v.variation_opentype = {WGHT: wght}
	return v


static func _bolder(base: Font, embolden: float) -> Font:
	if embolden <= 0.0:
		return base
	var v := FontVariation.new()
	v.base_font = base
	v.variation_embolden = embolden
	return v


## The standard cut-corner box: fill, border colour and width, corner cut,
## content margins and an optional soft shadow.
static func box(fill: Color, border: Color = LINE, border_width: int = BORDER, cut: int = CUT, margin: int = PAD, shadow: float = 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(cut)
	s.corner_detail = 1
	s.anti_aliasing = true
	s.anti_aliasing_size = 0.8
	s.set_content_margin_all(margin)
	if shadow > 0.0:
		s.shadow_color = Color(0, 0, 0, shadow)
		s.shadow_size = 14
		s.shadow_offset = Vector2(0, 4)
	return s


## A box cut only on two opposite corners (top-left, bottom-right): the
## signature shape for buttons and tabs.
static func box_diag(fill: Color, border: Color = LINE, border_width: int = BORDER, cut: int = CUT, margin: int = PAD) -> StyleBoxFlat:
	var s := box(fill, border, border_width, cut, margin)
	s.corner_radius_top_right = 0
	s.corner_radius_bottom_left = 0
	return s


## A thin accent line under a box (for headers, active tabs).
static func underline(fill: Color, accent: Color = CYAN, width: int = 2, margin: int = PAD) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = accent
	s.border_width_bottom = width
	s.set_content_margin_all(margin)
	return s


## A label in the design language.
static func label(text: String, size: int = SIZE_BODY, color: Color = TEXT, kind: String = "ui") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override(&"font", font(kind))
	l.add_theme_font_size_override(&"font_size", fs(size))
	l.add_theme_color_override(&"font_color", color)
	return l


## A small spaced-out caption (section headings): "◢ RESEARCH".
static func caption(text: String, color: Color = CYAN) -> Label:
	var l := label(text.to_upper(), SIZE_SMALL, color, "display")
	l.add_theme_constant_override(&"outline_size", 0)
	return l


## Applies the standard glow to a label (a soft shadow in its own colour):
## used sparingly for selected or critical text.
static func glow(l: Control, color: Color = CYAN, strength: float = 0.55) -> void:
	l.add_theme_color_override(&"font_shadow_color", Color(color.r, color.g, color.b, strength))
	l.add_theme_constant_override(&"shadow_outline_size", 6)
	l.add_theme_constant_override(&"shadow_offset_x", 0)
	l.add_theme_constant_override(&"shadow_offset_y", 0)
