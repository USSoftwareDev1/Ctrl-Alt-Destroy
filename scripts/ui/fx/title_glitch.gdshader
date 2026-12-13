shader_type canvas_item;
// Boot title break-up (Phase 23): drawn over the whole screen when the
// startup sound's drone arrives. The picture tears into horizontal bands,
// blocks jump sideways, the colour channels split apart, scanlines flicker,
// lines drop out and static sparkles, then everything fades to black.
// glitch 0..1 drives the damage, fade 0..1 the blackout. Presentation only.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float glitch = 0.0;
uniform float fade = 0.0;
uniform float seed = 0.0;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float t = floor(TIME * 24.0) + seed;          // stepped time: jumpy, not smooth
	// horizontal tear bands
	float band = floor(uv.y * 30.0);
	float r = hash(vec2(band, t));
	float tear = step(1.0 - glitch * 0.55, r) * (hash(vec2(band, t + 7.0)) - 0.5) * 0.14 * glitch;
	vec2 off = vec2(tear, 0.0);
	// whole blocks jump sideways
	vec2 blk = floor(uv * vec2(9.0, 16.0));
	if (hash(blk + t) > 1.0 - glitch * 0.2) {
		off.x += (hash(blk + t + 3.0) - 0.5) * 0.22 * glitch;
	}
	// colour channels split apart
	float split = 0.014 * glitch + abs(tear) * 0.5;
	vec3 col;
	col.r = texture(screen_tex, uv + off + vec2(split, 0.0)).r;
	col.g = texture(screen_tex, uv + off).g;
	col.b = texture(screen_tex, uv + off - vec2(split, 0.0)).b;
	// scanline flicker, line dropouts and static
	float scan = 0.82 + 0.18 * sin(uv.y * 900.0 + TIME * 40.0);
	col *= mix(1.0, scan, glitch);
	float drop = step(1.0 - glitch * 0.09, hash(vec2(band * 3.1, t * 1.7)));
	col = mix(col, vec3(0.0), drop * 0.9);
	col += (hash(uv * vec2(1920.0, 1080.0) + t) - 0.5) * 0.22 * glitch;
	// blackout
	col *= 1.0 - clamp(fade, 0.0, 1.0);
	COLOR = vec4(col, 1.0);
}
