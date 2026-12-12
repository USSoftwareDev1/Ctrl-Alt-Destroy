shader_type canvas_item;
// World map ocean (Phase 23): a deep gradient with a fine dot grid, a soft
// glow hugging every coastline (from assets/world_mask.png), a slow scan
// sweep and an urgency tint. Drawn behind the country fills, in the map's
// own projection (lon_range / lat_range map to the control's UV).

uniform sampler2D land_mask : filter_linear, repeat_enable;
uniform vec2 lon_range = vec2(-180.0, 180.0);
uniform vec2 lat_range = vec2(-58.0, 84.0);
uniform vec4 deep : source_color = vec4(0.008, 0.02, 0.032, 1.0);
uniform vec4 shallow : source_color = vec4(0.02, 0.05, 0.07, 1.0);
uniform vec4 accent : source_color = vec4(0.24, 0.86, 0.95, 1.0);
uniform vec4 urgent : source_color = vec4(1.0, 0.33, 0.37, 1.0);
uniform float urgency = 0.0;
uniform float time_scale = 1.0;
uniform float dot_spacing = 6.0;     // pixels between grid dots (at zoom 1)
uniform float zoom = 1.0;
uniform float coast_glow = 0.22;

vec2 to_mask(vec2 uv) {
	float lon = mix(lon_range.x, lon_range.y, uv.x);
	float lat = mix(lat_range.y, lat_range.x, uv.y);
	return vec2((lon + 180.0) / 360.0, (90.0 - lat) / 180.0);
}

void fragment() {
	vec2 m = to_mask(UV);
	float t = TIME * time_scale;
	// coastal proximity: average of the mask in rings around the point
	float near = 0.0;
	float r1 = 0.0025;
	float r2 = 0.0065;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398;
		vec2 o = vec2(cos(a), sin(a) * 2.0);
		near += texture(land_mask, m + o * r1).r * 0.6 + texture(land_mask, m + o * r2).r * 0.4;
	}
	near /= 8.0;
	vec4 acc = mix(accent, urgent, urgency * 0.6);
	vec3 col = mix(deep.rgb, shallow.rgb, near);
	col += acc.rgb * near * coast_glow;
	// fine dot grid (fades out when zoomed far in, stays crisp)
	vec2 px = FRAGCOORD.xy;
	vec2 cell = mod(px, dot_spacing) - dot_spacing * 0.5;
	float dotm = smoothstep(0.9, 0.3, length(cell));
	col += acc.rgb * dotm * 0.045 * (1.0 - near * 0.5);
	// slow vertical sweep
	float sweep = exp(-pow((UV.x - fract(t * 0.018)) * 14.0, 2.0));
	col += acc.rgb * sweep * 0.035;
	// latitude bands every 15 degrees, very faint
	float lat = mix(lat_range.y, lat_range.x, UV.y);
	float band = 1.0 - smoothstep(0.0, 0.35 / zoom, abs(fract(lat / 15.0 + 0.5) - 0.5) * 15.0);
	col += acc.rgb * band * 0.03;
	COLOR = vec4(col, 1.0);
}
