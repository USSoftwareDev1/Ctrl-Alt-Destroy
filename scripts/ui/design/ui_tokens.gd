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
const BG_DEEP := Color(0.016, 0.027, 0.039)        # behind everything
const BG := Color(0.027, 0.043, 0.059)             # screen background
const PANEL := Color(0.035, 0.059, 0.078, 0.94)    # panels
const PANEL_RAISED := Color(0.051, 0.082, 0.106, 0.97)
const PANEL_SUNKEN := Color(0.018, 0.032, 0.044, 0.96)  # terminal, inputs
const LINE := Color(0.106, 0.18, 0.22)             # dim borders
const LINE_BRIGHT := Color(0.18, 0.31, 0.37)       # hovered borders
const CYAN := Color(0.24, 0.86, 0.95)              # the accent
const CYAN_SOFT := Color(0.62, 0.93, 0.98)         # highlighted text
const CYAN_DIM := Color(0.12, 0.42, 0.48)          # quiet accent lines
const CYAN_GLOW := Color(0.24, 0.86, 0.95, 0.22)   # glows and fills
const TEAL := Color(0.16, 0.76, 0.66)              # positive / growth
const TEXT := Color(0.78, 0.85, 0.89)              # body text
const TEXT_BRIGHT := Color(0.93, 0.97, 0.99)       # values, titles
const TEXT_DIM := Color(0.5, 0.6, 0.66)            # labels
const TEXT_MUTED := Color(0.3, 0.38, 0.43)         # hints, disabled
const AMBER := Color(1.0, 0.71, 0.28)              # warning
const AMBER_DIM := Color(0.35, 0.24, 0.08)
const RED := Color(1.0, 0.33, 0.37)                # critical / danger
const RED_DIM := Color(0.33, 0.07, 0.09)
const VIOLET := Color(0.66, 0.55, 1.0)             # AI influence

# ---- Typography -----------------------------------------------------------------
const FONT_UI := "res://fonts/Rajdhani-SemiBold.ttf"
const FONT_UI_MEDIUM := "res://fonts/Rajdhani-Medium.ttf"
const FONT_UI_BOLD := "res://fonts/Rajdhani-Bold.ttf"
const FONT_DISPLAY := "res://fonts/Orbitron[wght].ttf"
const FONT_MONO := "res://fonts/JetBrainsMono[wght].ttf"
const FONT_TECH := "res://fonts/ShareTechMono-Regular.ttf"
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


## A font by role: "ui", "ui_medium", "ui_bold", "display", "display_bold",
## "mono", "mono_bold", "tech". Variable fonts get their weight here.
static func font(kind: String = "ui") -> Font:
	if _fonts.has(kind):
		return _fonts[kind]
	var f: Font
	match kind:
		"ui_medium": f = load(FONT_UI_MEDIUM)
		"ui_bold": f = load(FONT_UI_BOLD)
		"display", "display_bold":
			var v := FontVariation.new()
			v.base_font = load(FONT_DISPLAY)
			v.variation_opentype = {WGHT: 800 if kind == "display_bold" else 600}
			f = v
		"mono", "mono_bold":
			var v := FontVariation.new()
			v.base_font = load(FONT_MONO)
			v.variation_opentype = {WGHT: 700 if kind == "mono_bold" else 500}
			f = v
		"tech": f = load(FONT_TECH)
		_: f = load(FONT_UI)
	_fonts[kind] = f
	return f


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
	l.add_theme_font_size_override(&"font_size", size)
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
