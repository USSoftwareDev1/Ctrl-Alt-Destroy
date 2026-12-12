class_name UiPalettes
extends RefCounted
## Map colour palettes (Phase 23, Step 447). Each map overlay has a kind that
## says what its values mean, and each palette gives every kind a scale:
##   good_high  bad at 0, good at 100 (stability, sector health)
##   bad_high   calm at 0, alarming at 100 (alert level)
##   sequential low to high, neutral meaning (security)
##   influence  the AI's influence (always its own violet-family hue)
##   crisis     stepped by crisis stage (Stable .. Collapsed)
## Palettes: standard (the game's cool cyan look), deuteranopia and
## protanopia (blue-orange, safe for red-green colour blindness), tritanopia
## (red-teal, safe for blue-yellow), high_contrast. Critical states are also
## marked on the map with a ◆ symbol, so nothing relies on colour alone.

const KINDS := {&"social_stability": "good_high", &"security": "sequential", &"ai_influence": "influence", &"alert_level": "bad_high", &"crisis_pressure": "crisis"}

const PALETTES := {
	"standard": {"bad": Color(0.46, 0.08, 0.13), "mid": Color(0.56, 0.39, 0.12), "good": Color(0.08, 0.44, 0.46), "low": Color(0.04, 0.09, 0.12), "high": Color(0.2, 0.62, 0.76), "inf_low": Color(0.06, 0.07, 0.13), "inf_high": Color(0.56, 0.42, 0.96)},
	"deuteranopia": {"bad": Color(0.85, 0.37, 0.0), "mid": Color(0.55, 0.53, 0.5), "good": Color(0.12, 0.42, 0.85), "low": Color(0.05, 0.08, 0.14), "high": Color(0.3, 0.62, 0.95), "inf_low": Color(0.06, 0.07, 0.13), "inf_high": Color(0.95, 0.8, 0.3)},
	"protanopia": {"bad": Color(0.82, 0.45, 0.05), "mid": Color(0.55, 0.53, 0.5), "good": Color(0.15, 0.4, 0.82), "low": Color(0.05, 0.08, 0.14), "high": Color(0.3, 0.62, 0.95), "inf_low": Color(0.06, 0.07, 0.13), "inf_high": Color(0.95, 0.82, 0.35)},
	"tritanopia": {"bad": Color(0.82, 0.16, 0.26), "mid": Color(0.6, 0.6, 0.62), "good": Color(0.1, 0.62, 0.62), "low": Color(0.08, 0.08, 0.1), "high": Color(0.85, 0.3, 0.4), "inf_low": Color(0.07, 0.07, 0.09), "inf_high": Color(0.2, 0.85, 0.85)},
	"high_contrast": {"bad": Color(1.0, 0.18, 0.3), "mid": Color(1.0, 0.82, 0.25), "good": Color(0.25, 0.92, 1.0), "low": Color(0.0, 0.0, 0.0), "high": Color(1.0, 1.0, 1.0), "inf_low": Color(0.0, 0.0, 0.0), "inf_high": Color(1.0, 0.4, 1.0)},
}


static func kind_of(attribute: StringName, sector: StringName = &"") -> String:
	if sector != &"":
		return "good_high"
	return String(KINDS.get(attribute, "sequential"))


static func gradient_for(kind: String, palette: String) -> Gradient:
	var p: Dictionary = PALETTES.get(palette, PALETTES.standard)
	var g := Gradient.new()
	match kind:
		"good_high":
			g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
			g.colors = PackedColorArray([p.bad, p.mid, p.good])
		"bad_high":
			g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
			g.colors = PackedColorArray([p.low, p.mid, p.bad.lightened(0.15)])
		"influence":
			g.offsets = PackedFloat32Array([0.0, 1.0])
			g.colors = PackedColorArray([p.inf_low, p.inf_high])
		"crisis":
			g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
			g.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8, 0.95])
			var stable: Color = p.good
			var collapsed: Color = (p.bad as Color).darkened(0.45)
			g.colors = PackedColorArray([stable, stable.lerp(p.mid, 0.6), p.mid, (p.mid as Color).lerp(p.bad, 0.5), p.bad, collapsed])
		_:
			g.offsets = PackedFloat32Array([0.0, 1.0])
			g.colors = PackedColorArray([p.low, p.high])
	return g
