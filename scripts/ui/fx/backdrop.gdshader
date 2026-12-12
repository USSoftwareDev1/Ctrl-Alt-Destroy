shader_type canvas_item;
// The workstation backdrop (Phase 23): a deep gradient with a fine
// coordinate grid, a soft vignette, a faint film grain and a very slow scan
// band. Restrained by design: it gives depth without competing with content.
// time_scale 0 freezes it (reduced motion).

uniform vec4 base_color : source_color = vec4(0.027, 0.043, 0.059, 1.0);
uniform vec4 deep_color : source_color = vec4(0.008, 0.016, 0.024, 1.0);
uniform vec4 accent : source_color = vec4(0.24, 0.86, 0.95, 1.0);
uniform float grid_strength = 0.05;
uniform float grid_size = 48.0;
uniform float grain = 0.025;
uniform float band_strength = 0.035;
uniform float time_scale = 1.0;
uniform float urgency = 0.0;       // 0 calm .. 1 critical: warms the vignette
uniform vec4 urgent_color : source_color = vec4(0.55, 0.06, 0.08, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 px = UV / SCREEN_PIXEL_SIZE * SCREEN_PIXEL_SIZE;
	vec2 frag = FRAGCOORD.xy;
	float t = TIME * time_scale;
	// gradient: lighter toward the upper centre
	float g = smoothstep(1.3, 0.0, distance(UV, vec2(0.5, 0.25)));
	vec3 col = mix(deep_color.rgb, base_color.rgb, g);
	// grid: minor and major lines
	vec2 cell = mod(frag, grid_size);
	float minor = step(grid_size - 1.0, cell.x) + step(grid_size - 1.0, cell.y);
	vec2 big = mod(frag, grid_size * 4.0);
	float major = step(grid_size * 4.0 - 1.0, big.x) + step(grid_size * 4.0 - 1.0, big.y);
	float grid_fade = smoothstep(1.1, 0.2, distance(UV, vec2(0.5, 0.45)));
	col += accent.rgb * (min(minor, 1.0) * grid_strength * 0.5 + min(major, 1.0) * grid_strength) * grid_fade;
	// slow horizontal scan band
	float band = exp(-pow((UV.y - fract(t * 0.025)) * 9.0, 2.0));
	col += accent.rgb * band * band_strength;
	// vignette, warming with urgency
	float v = smoothstep(0.35, 1.05, distance(UV, vec2(0.5)));
	col = mix(col, deep_color.rgb * 0.6, v * 0.75);
	col += urgent_color.rgb * v * urgency * 0.45;
	// grain
	col += (hash(frag + floor(t * 24.0)) - 0.5) * grain;
	COLOR = vec4(col, 1.0);
}
