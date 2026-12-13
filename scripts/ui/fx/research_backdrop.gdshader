shader_type canvas_item;
// AI Lab backdrop (Phase 23, third pass): a dark holographic research table.
// A faint honeycomb grid etched into dark glass, a soft pool of light under
// the tree, slow light sweeps, fine grain and a vignette. Presentation only.

uniform vec4 accent : source_color = vec4(0.24, 0.86, 0.95, 1.0);
uniform vec4 base : source_color = vec4(0.02, 0.035, 0.048, 1.0);
uniform vec2 focus = vec2(0.55, 0.45);   // centre of the light pool (UV)
uniform float time_scale = 1.0;
uniform float hex_size = 34.0;           // pixels per grid cell

float hex_dist(vec2 p) {
	p = abs(p);
	return max(dot(p, normalize(vec2(1.0, 1.7320508))), p.x);
}

// distance to the nearest honeycomb edge, in cell units
float hex_grid(vec2 uv) {
	vec2 r = vec2(1.0, 1.7320508);
	vec2 h = r * 0.5;
	vec2 a = mod(uv, r) - h;
	vec2 b = mod(uv - h, r) - h;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	return 0.5 - hex_dist(g);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 px = FRAGCOORD.xy;
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	float t = TIME * time_scale;
	vec3 col = base.rgb;
	// pool of light under the tree
	vec2 d = (UV - focus) * vec2(1.6, 1.0);
	float pool = exp(-dot(d, d) * 3.2);
	col += accent.rgb * pool * 0.055;
	col += vec3(0.6, 0.8, 1.0) * pool * 0.012;
	// honeycomb etched into the glass
	float e = hex_grid(px / hex_size);
	float line = 1.0 - smoothstep(0.0, 0.035, e);
	col += accent.rgb * line * (0.022 + pool * 0.05);
	// a few cells lit, slowly breathing
	vec2 cell = floor(px / (hex_size * 1.7320508));
	float lit = step(0.985, hash(cell)) * (0.5 + 0.5 * sin(t * 0.6 + hash(cell + 3.1) * 6.283));
	col += accent.rgb * lit * smoothstep(0.1, 0.4, e) * 0.035;
	// slow diagonal light sweep
	float sweep = exp(-pow((UV.x + UV.y * 0.35 - fract(t * 0.025) * 1.8 + 0.2) * 7.0, 2.0));
	col += accent.rgb * sweep * 0.025;
	// vignette and grain
	vec2 v = UV - 0.5;
	col *= 1.0 - dot(v, v) * 0.9;
	col += (hash(px + fract(t) * 17.0) - 0.5) * 0.012;
	COLOR = vec4(col, 1.0);
}
