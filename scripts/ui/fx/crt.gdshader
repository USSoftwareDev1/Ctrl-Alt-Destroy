shader_type canvas_item;
// Optional CRT overlay (Step 434): thin scanlines, a faint aperture pattern
// and a soft edge darkening, drawn as a transparent layer over the whole
// interface. Subtle on purpose: text stays fully readable. It never reads the
// screen, so it costs almost nothing.

uniform float strength = 0.10;      // scanline darkness
uniform float line_spacing = 3.0;   // pixels between scanlines
uniform float edge = 0.22;          // edge darkening
uniform float flicker = 0.006;
uniform float time_scale = 1.0;

void fragment() {
	float y = FRAGCOORD.y;
	float line = step(line_spacing - 1.0, mod(y, line_spacing));
	float aperture = step(2.0, mod(FRAGCOORD.x, 3.0)) * 0.25;
	float v = smoothstep(0.55, 1.1, distance(UV, vec2(0.5)));
	float a = line * strength + aperture * strength * 0.25 + v * edge;
	a += sin(TIME * time_scale * 60.0) * flicker;
	COLOR = vec4(0.0, 0.0, 0.0, clamp(a, 0.0, 0.6));
}
