shader_type canvas_item;
// World map base (Phase 23, third pass): NASA Blue Marble satellite imagery
// (public domain, assets/map/earth_blue_marble.jpg) in the map's own
// equirectangular projection, graded for a darkened operations room: a little
// desaturated, deeper oceans with lighter shelves along the coasts, a soft
// sun glint drifting across the sea and a faint urgency tint. Drawn behind
// the country fills.

uniform sampler2D earth : filter_linear_mipmap, repeat_enable;
uniform sampler2D land_mask : filter_linear, repeat_enable;
uniform vec2 lon_range = vec2(-180.0, 180.0);
uniform vec2 lat_range = vec2(-58.0, 84.0);
uniform vec4 accent : source_color = vec4(0.24, 0.86, 0.95, 1.0);
uniform vec4 urgent : source_color = vec4(1.0, 0.33, 0.37, 1.0);
uniform float urgency = 0.0;
uniform float time_scale = 1.0;
uniform float zoom = 1.0;
uniform float brightness = 0.82;
uniform float saturation = 0.78;

vec2 to_globe(vec2 uv) {
	float lon = mix(lon_range.x, lon_range.y, uv.x);
	float lat = mix(lat_range.y, lat_range.x, uv.y);
	return vec2((lon + 180.0) / 360.0, (90.0 - lat) / 180.0);
}

void fragment() {
	vec2 g = to_globe(UV);
	float t = TIME * time_scale;
	vec3 col = texture(earth, g).rgb;
	float land = texture(land_mask, g).r;
	// coastal shelves: how much land is nearby
	float near = 0.0;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398;
		vec2 o = vec2(cos(a), sin(a) * 2.0);
		near += texture(land_mask, g + o * 0.003).r * 0.6 + texture(land_mask, g + o * 0.008).r * 0.4;
	}
	near /= 8.0;
	float sea = 1.0 - land;
	// grade: cooler, a touch desaturated, darker
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l), col, saturation);
	col = pow(col, vec3(1.08)) * brightness;
	// deep ocean darker and bluer, shelves lighter and greener
	vec3 deep = col * vec3(0.55, 0.7, 0.95);
	vec3 shelf = col * vec3(0.9, 1.08, 1.1) + vec3(0.0, 0.025, 0.035);
	col = mix(col, mix(deep, shelf, smoothstep(0.0, 0.6, near)), sea);
	// a soft sun glint drifting slowly over the sea
	vec2 sun = vec2(fract(0.62 - t * 0.004), 0.42);
	vec2 d = (g - sun) * vec2(1.0, 1.9);
	col += vec3(0.75, 0.85, 1.0) * exp(-dot(d, d) * 26.0) * 0.07 * sea;
	// faint graticule every 30 degrees and urgency tint
	float lat = mix(lat_range.y, lat_range.x, UV.y);
	float lon = mix(lon_range.x, lon_range.y, UV.x);
	float gl = 1.0 - smoothstep(0.0, 0.18 / zoom, min(abs(fract(lat / 30.0 + 0.5) - 0.5) * 30.0, abs(fract(lon / 30.0 + 0.5) - 0.5) * 30.0));
	vec3 acc = mix(accent.rgb, urgent.rgb, urgency * 0.6);
	col += acc * gl * 0.05;
	col = mix(col, col * vec3(1.15, 0.85, 0.85), urgency * 0.25);
	COLOR = vec4(col, 1.0);
}
