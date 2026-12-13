shader_type canvas_item;
// Rendered icons (Phase 23, third pass) are painted with cyan light in dark
// metal. This recolours only the cyan light to any tint (the colour scheme's
// accent, an ability group's colour) and leaves the metal, glass and any
// other coloured detail (a red lever, a hot needle) untouched. "locked"
// drains colour and light for unavailable items; "glow" lifts the emissive
// parts for hover and selection.

uniform vec4 tint : source_color = vec4(0.24, 0.86, 0.95, 1.0);
uniform float locked : hint_range(0.0, 1.0) = 0.0;
uniform float glow : hint_range(0.0, 2.0) = 0.0;
uniform float brightness = 1.0;

const float SOURCE_HUE = 0.515;   // the cyan the icons were rendered with

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	vec3 hsv = rgb2hsv(c.rgb);
	float hd = abs(fract(hsv.x - SOURCE_HUE + 0.5) - 0.5);
	float w = smoothstep(0.1, 0.3, hsv.y) * (1.0 - smoothstep(0.09, 0.17, hd));
	vec3 th = rgb2hsv(tint.rgb);
	float sat = hsv.y * clamp(th.y / 0.72, 0.0, 1.25);
	vec3 rec = hsv2rgb(vec3(th.x, sat, hsv.z));
	vec3 col = mix(c.rgb, rec, w);
	// emissive lift for hover / selection
	col += rec * w * glow * 0.35 * hsv.z;
	// locked: grey, darker, with the light switched off
	float g = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(g * 0.55), locked * 0.85);
	col *= brightness;
	COLOR = vec4(col, c.a);
}
