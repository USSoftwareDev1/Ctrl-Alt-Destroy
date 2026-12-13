shader_type canvas_item;
// Drifting cloud cover over the world map (Phase 23, third pass): soft
// procedural clouds in the map's projection, moving slowly east, with the
// shadows they cast on the ground. Kept thin so the overlay colours beneath
// stay readable. Drawn over the country fills, under borders and selection.

uniform vec2 lon_range = vec2(-180.0, 180.0);
uniform vec2 lat_range = vec2(-58.0, 84.0);
uniform float time_scale = 1.0;
uniform float coverage = 0.56;   // 0 = clear sky, 1 = overcast
uniform float opacity = 0.46;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 6; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v;
}

float clouds(vec2 geo, float t) {
	// geo: lon, lat in degrees. Stretched east-west like weather systems,
	// heavier in the mid latitudes and the tropics' convergence band.
	vec2 p = vec2(geo.x / 360.0 * 9.0 - t * 0.012, geo.y / 180.0 * 7.5);
	vec2 w = vec2(fbm(p * 0.7 + t * 0.004), fbm(p * 0.7 + 5.2));
	float n = fbm(p + w * 1.6);
	float band = 0.8 + 0.2 * cos(radians(geo.y) * 6.0);
	return smoothstep(1.0 - coverage, 1.0 - coverage + 0.28, n * band);
}

void fragment() {
	float lon = mix(lon_range.x, lon_range.y, UV.x);
	float lat = mix(lat_range.y, lat_range.x, UV.y);
	float t = TIME * time_scale;
	float c = clouds(vec2(lon, lat), t);
	float sh = clouds(vec2(lon + 1.2, lat + 1.0), t);   // shadow cast down-left
	vec4 shadow = vec4(0.0, 0.0, 0.02, sh * (1.0 - c) * opacity * 0.55);
	vec4 cloud = vec4(vec3(0.86, 0.9, 0.95), c * opacity);
	COLOR = vec4(mix(shadow.rgb, cloud.rgb, cloud.a / max(0.001, cloud.a + shadow.a * (1.0 - cloud.a))), cloud.a + shadow.a * (1.0 - cloud.a));
}
