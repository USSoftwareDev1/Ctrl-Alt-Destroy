shader_type canvas_item;
// Holographic globe (Phase 23): the real continents (assets/world_mask.png)
// projected onto a slowly turning sphere as a fine dot matrix, with a faint
// graticule, a rim light, a slow scan sweep and an optional pulse marker.
// Draw it on a square ColorRect. time_scale 0 stops the rotation.

uniform sampler2D land_mask : filter_linear, repeat_enable;
uniform vec4 accent : source_color = vec4(0.24, 0.86, 0.95, 1.0);
uniform vec4 dim : source_color = vec4(0.12, 0.42, 0.48, 1.0);
uniform float rotation_speed = 0.035;
uniform float time_scale = 1.0;
uniform float tilt = 0.32;
uniform float dot_density = 150.0;
uniform float brightness = 1.0;
uniform vec2 marker_lonlat = vec2(-999.0, 0.0);   // degrees; off-globe = none


void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * 1.22;
	float r2 = dot(p, p);
	float t = TIME * time_scale;
	// outer atmosphere ring
	float ring = smoothstep(1.06, 1.0, sqrt(r2)) * smoothstep(0.86, 1.0, sqrt(r2));
	if (r2 > 1.0) {
		float halo = smoothstep(1.18, 1.0, sqrt(r2));
		COLOR = vec4(accent.rgb, halo * 0.10 * brightness);
	} else {
		float z = sqrt(1.0 - r2);
		vec3 n = vec3(p.x, -p.y, z);
		// tilt around X
		float ct = cos(tilt); float st = sin(tilt);
		n = vec3(n.x, n.y * ct - n.z * st, n.y * st + n.z * ct);
		float lat = asin(clamp(n.y, -1.0, 1.0));
		float lon = atan(n.x, n.z) + t * rotation_speed * 2.0 * PI;
		vec2 eq = vec2(fract(lon / (2.0 * PI) + 0.5), 0.5 - lat / PI);
		float land = texture(land_mask, eq).r;
		// dot matrix
		vec2 cell = fract(vec2(eq.x * dot_density * 2.0, eq.y * dot_density));
		float d = length(cell - 0.5);
		float dotm = smoothstep(0.42, 0.18, d);
		// graticule every 15 degrees
		float glon = abs(fract(lon / (PI / 12.0)) - 0.5);
		float glat = abs(fract(lat / (PI / 12.0)) - 0.5);
		float grid = (smoothstep(0.485, 0.5, glon) + smoothstep(0.485, 0.5, glat)) * 0.5;
		// lighting: rim + soft front
		float rim = pow(1.0 - z, 2.2);
		float front = 0.35 + 0.65 * z;
		vec3 col = vec3(0.0);
		float a = 0.0;
		col += accent.rgb * land * dotm * front * 1.1;
		a += land * dotm * front * 0.95;
		col += dim.rgb * (1.0 - land) * 0.06;
		a += (1.0 - land) * 0.10 + 0.08;
		col += dim.rgb * grid * 0.6;
		a += grid * 0.18;
		col += accent.rgb * rim * 0.55;
		a += rim * 0.5;
		// scan sweep
		float sweep = exp(-pow((p.y - (fract(t * 0.07) * 2.4 - 1.2)) * 7.0, 2.0));
		col += accent.rgb * sweep * 0.18;
		a += sweep * 0.08;
		// pulse marker
		if (marker_lonlat.x > -500.0) {
			float mlon = radians(marker_lonlat.x) ;
			float mlat = radians(marker_lonlat.y);
			vec2 meq = vec2(fract(mlon / (2.0 * PI) + 0.5), 0.5 - mlat / PI);
			vec2 dd = vec2(min(abs(eq.x - meq.x), 1.0 - abs(eq.x - meq.x)) * 2.0, eq.y - meq.y);
			float md = length(dd);
			float pulse = fract(t * 0.6);
			float ringm = smoothstep(0.004, 0.0, abs(md - pulse * 0.05)) * (1.0 - pulse);
			col += vec3(1.0, 0.35, 0.37) * (ringm + smoothstep(0.006, 0.0, md));
			a += ringm + smoothstep(0.006, 0.0, md);
		}
		COLOR = vec4(col * brightness, clamp(a * brightness, 0.0, 1.0));
	}
	COLOR.a = max(COLOR.a, ring * 0.0);
}
