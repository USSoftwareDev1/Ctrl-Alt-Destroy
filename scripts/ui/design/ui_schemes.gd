extends RefCounted
## Interface colour schemes (Phase 23, third pass). Each scheme replaces the
## UiTokens palette: "CYAN" is always the scheme's accent, whatever its hue.
## Semantic colours keep their meaning in every scheme: TEAL = positive,
## AMBER = warning, RED = critical, VIOLET = the AI's influence. Where a
## scheme's accent would collide with one of them, that colour is shifted so
## the meaning stays readable.
##
## Presentation only. The player picks one in Settings > Display; UiSettings
## stores it ("scheme") and applies it before any screen is built.

const DEFAULT := "cyan"
const ORDER := ["cyan", "phosphor", "crimson", "ember", "arctic"]

## id -> {name, blurb, colors{token: Color}}.
const SCHEMES := {
	"cyan": {
		"name": "Cyan Command",
		"blurb": "Cold cyan on deep navy: the classified command centre.",
		"colors": {
			"BG_DEEP": Color(0.016, 0.027, 0.039), "BG": Color(0.027, 0.043, 0.059),
			"PANEL": Color(0.035, 0.059, 0.078, 0.94), "PANEL_RAISED": Color(0.051, 0.082, 0.106, 0.97),
			"PANEL_SUNKEN": Color(0.018, 0.032, 0.044, 0.96),
			"LINE": Color(0.106, 0.18, 0.22), "LINE_BRIGHT": Color(0.18, 0.31, 0.37),
			"CYAN": Color(0.24, 0.86, 0.95), "CYAN_SOFT": Color(0.62, 0.93, 0.98),
			"CYAN_DIM": Color(0.12, 0.42, 0.48), "CYAN_GLOW": Color(0.24, 0.86, 0.95, 0.22),
			"TEAL": Color(0.16, 0.76, 0.66),
			"TEXT": Color(0.78, 0.85, 0.89), "TEXT_BRIGHT": Color(0.93, 0.97, 0.99),
			"TEXT_DIM": Color(0.5, 0.6, 0.66), "TEXT_MUTED": Color(0.3, 0.38, 0.43),
			"AMBER": Color(1.0, 0.71, 0.28), "AMBER_DIM": Color(0.35, 0.24, 0.08),
			"RED": Color(1.0, 0.33, 0.37), "RED_DIM": Color(0.33, 0.07, 0.09),
			"VIOLET": Color(0.66, 0.55, 1.0),
		},
	},
	"phosphor": {
		"name": "Phosphor Green",
		"blurb": "Green phosphor on black glass: an old military terminal.",
		"colors": {
			"BG_DEEP": Color(0.01, 0.024, 0.016), "BG": Color(0.018, 0.04, 0.027),
			"PANEL": Color(0.026, 0.056, 0.038, 0.94), "PANEL_RAISED": Color(0.04, 0.078, 0.053, 0.97),
			"PANEL_SUNKEN": Color(0.012, 0.03, 0.02, 0.96),
			"LINE": Color(0.09, 0.19, 0.12), "LINE_BRIGHT": Color(0.16, 0.33, 0.21),
			"CYAN": Color(0.32, 0.96, 0.5), "CYAN_SOFT": Color(0.72, 1.0, 0.8),
			"CYAN_DIM": Color(0.13, 0.45, 0.24), "CYAN_GLOW": Color(0.32, 0.96, 0.5, 0.22),
			"TEAL": Color(0.36, 0.86, 0.98),
			"TEXT": Color(0.78, 0.9, 0.8), "TEXT_BRIGHT": Color(0.93, 1.0, 0.94),
			"TEXT_DIM": Color(0.5, 0.64, 0.53), "TEXT_MUTED": Color(0.29, 0.4, 0.31),
			"AMBER": Color(1.0, 0.74, 0.26), "AMBER_DIM": Color(0.34, 0.24, 0.07),
			"RED": Color(1.0, 0.34, 0.33), "RED_DIM": Color(0.32, 0.07, 0.07),
			"VIOLET": Color(0.7, 0.58, 1.0),
		},
	},
	"crimson": {
		"name": "Crimson Protocol",
		"blurb": "Red, black and white: stark, aggressive, unmistakable.",
		"colors": {
			"BG_DEEP": Color(0.012, 0.012, 0.014), "BG": Color(0.028, 0.028, 0.031),
			"PANEL": Color(0.042, 0.042, 0.046, 0.95), "PANEL_RAISED": Color(0.066, 0.066, 0.071, 0.97),
			"PANEL_SUNKEN": Color(0.02, 0.02, 0.022, 0.96),
			"LINE": Color(0.19, 0.19, 0.2), "LINE_BRIGHT": Color(0.34, 0.34, 0.36),
			"CYAN": Color(0.95, 0.17, 0.22), "CYAN_SOFT": Color(1.0, 0.78, 0.79),
			"CYAN_DIM": Color(0.44, 0.07, 0.1), "CYAN_GLOW": Color(0.95, 0.17, 0.22, 0.22),
			"TEAL": Color(0.86, 0.9, 0.94),
			"TEXT": Color(0.86, 0.86, 0.88), "TEXT_BRIGHT": Color(1.0, 1.0, 1.0),
			"TEXT_DIM": Color(0.58, 0.58, 0.6), "TEXT_MUTED": Color(0.35, 0.35, 0.37),
			"AMBER": Color(1.0, 0.72, 0.3), "AMBER_DIM": Color(0.35, 0.24, 0.08),
			"RED": Color(1.0, 0.45, 0.2), "RED_DIM": Color(0.36, 0.12, 0.04),
			"VIOLET": Color(0.7, 0.6, 1.0),
		},
	},
	"ember": {
		"name": "Ember Ops",
		"blurb": "Burnt amber on warm black: a night-shift operations bunker.",
		"colors": {
			"BG_DEEP": Color(0.026, 0.018, 0.01), "BG": Color(0.045, 0.031, 0.018),
			"PANEL": Color(0.062, 0.043, 0.026, 0.94), "PANEL_RAISED": Color(0.088, 0.062, 0.038, 0.97),
			"PANEL_SUNKEN": Color(0.03, 0.021, 0.012, 0.96),
			"LINE": Color(0.22, 0.15, 0.08), "LINE_BRIGHT": Color(0.38, 0.26, 0.13),
			"CYAN": Color(1.0, 0.6, 0.16), "CYAN_SOFT": Color(1.0, 0.86, 0.64),
			"CYAN_DIM": Color(0.46, 0.26, 0.06), "CYAN_GLOW": Color(1.0, 0.6, 0.16, 0.22),
			"TEAL": Color(0.5, 0.88, 0.62),
			"TEXT": Color(0.9, 0.84, 0.76), "TEXT_BRIGHT": Color(1.0, 0.97, 0.92),
			"TEXT_DIM": Color(0.64, 0.56, 0.46), "TEXT_MUTED": Color(0.4, 0.34, 0.27),
			"AMBER": Color(1.0, 0.92, 0.38), "AMBER_DIM": Color(0.34, 0.3, 0.08),
			"RED": Color(1.0, 0.3, 0.3), "RED_DIM": Color(0.34, 0.07, 0.07),
			"VIOLET": Color(0.7, 0.58, 1.0),
		},
	},
	"arctic": {
		"name": "Arctic White",
		"blurb": "Ice white and steel: a clean, clinical research facility.",
		"colors": {
			"BG_DEEP": Color(0.018, 0.022, 0.028), "BG": Color(0.035, 0.041, 0.05),
			"PANEL": Color(0.05, 0.058, 0.07, 0.94), "PANEL_RAISED": Color(0.075, 0.085, 0.1, 0.97),
			"PANEL_SUNKEN": Color(0.025, 0.03, 0.037, 0.96),
			"LINE": Color(0.17, 0.2, 0.24), "LINE_BRIGHT": Color(0.32, 0.37, 0.43),
			"CYAN": Color(0.84, 0.92, 1.0), "CYAN_SOFT": Color(1.0, 1.0, 1.0),
			"CYAN_DIM": Color(0.33, 0.39, 0.47), "CYAN_GLOW": Color(0.84, 0.92, 1.0, 0.2),
			"TEAL": Color(0.3, 0.86, 0.72),
			"TEXT": Color(0.82, 0.86, 0.9), "TEXT_BRIGHT": Color(1.0, 1.0, 1.0),
			"TEXT_DIM": Color(0.56, 0.61, 0.67), "TEXT_MUTED": Color(0.34, 0.38, 0.43),
			"AMBER": Color(1.0, 0.72, 0.3), "AMBER_DIM": Color(0.35, 0.24, 0.08),
			"RED": Color(1.0, 0.33, 0.37), "RED_DIM": Color(0.33, 0.07, 0.09),
			"VIOLET": Color(0.68, 0.58, 1.0),
		},
	},
}


static func get_scheme(id: String) -> Dictionary:
	return SCHEMES.get(id, SCHEMES[DEFAULT])


static func get_name_of(id: String) -> String:
	return String(get_scheme(id).name)
