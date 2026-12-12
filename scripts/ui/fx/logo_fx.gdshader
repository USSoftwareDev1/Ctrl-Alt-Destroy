shader_type canvas_item;
// Studio logo transition (Phase 23 boot): horizontal glitch slices with a
// colour split, a gradual recolour from the logo's own red into the game's
// cyan palette, and a noise dissolve with a glowing cyan edge.
//   glitch   0..1  slice displacement and colour split
//   tint     0..1  0 = original colours, 1 = fully recoloured to the theme
//   dissolve 0..1  0 = solid, 1 = gone

uniform float glitch = 0.0;
uniform float tint = 0.0;
uniform float dissolve = 0.0;
uniform float seed = 0.0;
uniform vec4 theme_dark : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 theme_mid : source_color = vec4(0.12, 0.55, 0.65, 1.0);
uniform vec4 theme_bright : source_color = vec4(0.62, 0.95, 1.0, 1.0);

float hash(float n) { return fract(sin(n) * 43758.5453); }
float hash2(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	float a = hash2(i), b = hash2(i + vec2(1, 0)), c = hash2(i + vec2(0, 1)), d = hash2(i + vec2(1, 1));
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	vec2 uv = UV;
	float t = floor(TIME * 18.0) + seed;
	// glitch: displace random horizontal bands
	float band = floor(uv.y * 38.0);
	float r = hash(band * 7.13 + t);
	float shift = (r > 1.0 - glitch * 0.55) ? (hash(band + t * 1.7) - 0.5) * 0.12 * glitch : 0.0;
	uv.x += shift;
	float split = 0.012 * glitch;
	vec4 base = texture(TEXTURE, uv);
	float cr = texture(TEXTURE, uv + vec2(split, 0.0)).r;
	float cb = texture(TEXTURE, uv - vec2(split, 0.0)).b;
	vec3 col = vec3(cr, base.g, cb);
	// the artwork's black background becomes transparent, so only the art
	// recolours and dissolves (no visible rectangle)
	float ink = smoothstep(0.02, 0.10, max(max(col.r, col.g), col.b));
	// recolour into the theme by brightness
	float lum = max(max(col.r, col.g), col.b) * 0.7 + dot(col, vec3(0.299, 0.587, 0.114)) * 0.3;
	vec3 themed = lum < 0.5 ? mix(theme_dark.rgb, theme_mid.rgb, lum * 2.0) : mix(theme_mid.rgb, theme_bright.rgb, (lum - 0.5) * 2.0);
	col = mix(col, themed, tint);
	// occasional scanline flicker while glitching
	col *= 1.0 - glitch * 0.25 * step(0.5, fract(uv.y * 240.0));
	// dissolve with a glowing edge
	float n = noise(UV * vec2(28.0, 18.0)) * 0.7 + noise(UV * 90.0) * 0.3;
	float edge = smoothstep(dissolve - 0.06, dissolve, n);
	float alive = step(dissolve, n);
	vec3 edge_col = theme_bright.rgb * (1.0 - smoothstep(dissolve, dissolve + 0.06, n)) * 2.0 * step(0.001, dissolve);
	col += edge_col * (1.0 - alive * 0.0);
	COLOR = vec4(col, base.a * ink * mix(alive, edge, 0.5) * step(dissolve, n + 0.02));
}
