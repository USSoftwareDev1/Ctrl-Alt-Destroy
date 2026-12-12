shader_type canvas_item;
render_mode blend_add;
// World map land texture (Phase 23): drawn additively over the country fills,
// only where there is land. A fine scanline weave and a soft shimmer that
// drifts slowly across the continents: the map feels alive without
// competing with the overlay colours.

uniform sampler2D land_mask : filter_linear, repeat_enable;
uniform vec2 lon_range = vec2(-180.0, 180.0);
uniform vec2 lat_range = vec2(-58.0, 84.0);
uniform vec4 accent : source_color = vec4(0.24, 0.86, 0.95, 1.0);
uniform float time_scale = 1.0;
uniform float strength = 1.0;

void fragment() {
	float lon = mix(lon_range.x, lon_range.y, UV.x);
	float lat = mix(lat_range.y, lat_range.x, UV.y);
	vec2 m = vec2((lon + 180.0) / 360.0, (90.0 - lat) / 180.0);
	float land = texture(land_mask, m).r;
	float t = TIME * time_scale;
	float lines = step(1.0, mod(FRAGCOORD.y, 3.0)) * 0.018;
	float shimmer = 0.5 + 0.5 * sin(UV.x * 18.0 - t * 0.35 + sin(UV.y * 11.0 + t * 0.2) * 1.6);
	float a = land * (lines + pow(shimmer, 6.0) * 0.045) * strength;
	COLOR = vec4(accent.rgb * a, 1.0);
}
