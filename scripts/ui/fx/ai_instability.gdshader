shader_type canvas_item;
// Phase 23: the AI's instability bleeding into the workstation display.
// intensity (0–1) follows the AI's Volatility: faint colour fringing and
// rare tearing lines. burst (0–1) is a short malfunction glitch.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float intensity = 0.0;
uniform float burst = 0.0;
uniform float motion = 1.0;   // 0 = reduced motion: no tearing, haze only

float hash(float n) { return fract(sin(n) * 43758.5453); }

void fragment() {
	vec2 uv = SCREEN_UV;
	float amt = intensity * intensity * 0.6 + burst;
	float band = floor(uv.y * 48.0);
	float tick = floor(TIME * (5.0 + burst * 24.0));
	float r = hash(band * 1.7 + tick * 13.1);
	float tear = step(1.0 - 0.05 * amt - burst * 0.3, r) * (hash(band * 3.7 + tick) - 0.5) * (0.01 * amt + 0.035 * burst);
	uv.x += tear * motion;
	float split = (0.0012 * amt + 0.007 * burst) * motion;
	vec3 col;
	col.r = texture(screen_tex, uv + vec2(split, 0.0)).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - vec2(split, 0.0)).b;
	vec2 d = SCREEN_UV - 0.5;
	float vig = smoothstep(0.38, 0.8, length(d * vec2(1.6, 1.0)));
	col += vec3(0.16, 0.1, 0.34) * vig * (0.45 * intensity + 0.9 * burst);
	col += vec3(0.1, 0.06, 0.2) * burst * 0.25;
	COLOR = vec4(col, 1.0);
}
