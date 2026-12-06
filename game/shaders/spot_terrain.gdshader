// The quarry: scanned rock on the steep walls (triplanar), river pebbles on the lake floor, mossy
// grass on top. Under water the rock gets darker, bluer and lit by moving caustics.
shader_type spatial;
render_mode cull_back;

uniform sampler2D rock_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pebble_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pebble_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lichen_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lichen_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float ground_scale = 0.24;
uniform float rock_scale = 0.075;
uniform float pebble_scale = 0.22;
uniform float grass_scale = 0.09;
uniform float now = 0.0;
uniform vec3 rock_tint : source_color = vec3(1.0);

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 tri_weights(vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	return w / (w.x + w.y + w.z);
}

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// distance to the nearest cell border of a drifting Voronoi pattern: bright thin lines = caustics
float cell_edge(vec2 x, float t) {
	vec2 n = floor(x);
	vec2 f = fract(x);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash2(n + g);
			o = 0.5 + 0.45 * sin(t + 6.2831 * o);
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return sqrt(d2) - sqrt(d1);
}

float caustic(vec2 p, float t) {
	vec2 w = p + vec2(sin(p.y * 0.9 + t * 0.7), cos(p.x * 0.8 - t * 0.6)) * 0.25;
	float a = 1.0 - smoothstep(0.0, 0.16, cell_edge(w * 0.9, t * 0.9));
	float b = 1.0 - smoothstep(0.0, 0.2, cell_edge(w * 1.37 + 3.1, -t * 0.8));
	return pow(a * b, 1.4) * 1.6 + a * 0.12;
}

// low-frequency value noise for breaking up tiling
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash2(i).x;
	float b = hash2(i + vec2(1.0, 0.0)).x;
	float c = hash2(i + vec2(0.0, 1.0)).x;
	float d = hash2(i + vec2(1.0, 1.0)).x;
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

vec3 tri(sampler2D t, vec3 p, vec3 w, float s) {
	return texture(t, p.zy * s).rgb * w.x + texture(t, p.xz * s).rgb * w.y + texture(t, p.xy * s).rgb * w.z;
}

void fragment() {
	// project the textures by the real face direction, not the smoothed normal: on the steep rows at the
	// lip the smoothed normal is half way between floor and wall and stretched the texture into streaks
	vec3 n = normalize(cross(dFdy(wpos), dFdx(wpos)));
	if (dot(n, wnrm) < 0.0) {
		n = -n;
	}
	vec3 w = tri_weights(n);
	// patchiness at two sizes hides the texture repeat
	float m1 = vnoise(wpos.xz * 0.045 + wpos.y * 0.03);
	float m2 = vnoise(wpos.xz * 0.17 + 11.0);
	// rock, triplanar, at two scales
	vec3 ra = mix(tri(rock_albedo, wpos, w, rock_scale), tri(rock_albedo, wpos, w, rock_scale * 0.27), 0.45 * m1);
	vec3 rn = tri(rock_normal, wpos, w, rock_scale);
	// close to the camera (the ledge at your feet) add fine detail so it stays sharp
	float near = 1.0 - smoothstep(3.0, 12.0, distance(wpos, CAMERA_POSITION_WORLD));
	if (near > 0.0) {
		// lichen and grain up close: its brightness pattern on top of the rock colour (its own colour is darker)
		vec3 la = tri(lichen_albedo, wpos, w, 0.45);
		float ll = dot(la, vec3(0.3, 0.5, 0.2));
		vec3 lichen = mix(vec3(1.0), vec3(0.8, 0.92, 0.86), smoothstep(0.1, 0.2, ll));
		ra = mix(ra, ra * clamp(ll / 0.055, 0.45, 1.7) * lichen, near * 0.75);
		rn = mix(rn, tri(lichen_normal, wpos, w, 0.45), near * 0.7);
	}
	ra *= rock_tint * mix(0.75, 1.15, m2);
	float flat_ = smoothstep(0.62, 0.86, n.y);
	vec3 alb = ra;
	vec3 nm = rn;
	float rough = 0.85;
	if (wpos.y < 0.4) {
		// lake floor: pebbles on the gentle slopes, in patches between bare rock
		vec2 q = wpos.xz * pebble_scale;
		vec3 pa = mix(texture(pebble_albedo, q).rgb, texture(pebble_albedo, q * 0.37 + 0.5).rgb, m2 * 0.6);
		vec3 pn = texture(pebble_normal, q).rgb;
		float pebbles = flat_ * smoothstep(0.3, 0.6, m1 + m2 * 0.4);
		alb = mix(ra, pa * mix(0.8, 1.1, m1), pebbles);
		nm = mix(rn, pn, pebbles);
		rough = 0.7;
	} else {
		// grass with stones in it (two sizes against tiling), with the aerial grass for the big patches
		vec2 q = wpos.xz * ground_scale;
		vec3 ga = mix(texture(ground_albedo, q).rgb, texture(ground_albedo, q * 0.29 + 0.37).rgb, 0.45 * m2);
		vec3 gn = texture(ground_normal, q).rgb;
		vec3 macro = texture(grass_albedo, wpos.xz * grass_scale * 0.5).rgb;
		ga *= 1.35 * clamp(dot(macro, vec3(0.3, 0.5, 0.2)) / 0.117, 0.75, 1.25);
		float g = smoothstep(1.5, 3.0, wpos.y) * flat_ * smoothstep(0.25, 0.55, m1 + 0.2);
		alb = mix(ra, ga * mix(0.85, 1.1, m1), g);
		nm = mix(rn, gn, g);
	}
	// wet band at the waterline
	float wet = 1.0 - smoothstep(0.0, 0.7, wpos.y);
	alb *= mix(1.0, 0.6, wet);
	rough = mix(rough, 0.35, wet * step(0.0, wpos.y));
	vec3 em = vec3(0.0);
	if (wpos.y < 0.0) {
		float depth = -wpos.y;
		// projected from above, so only on floors and gentle slopes (on a wall it smears into streaks)
		float c = caustic(wpos.xz * 0.7, now) * exp(-depth * 0.1) * smoothstep(0.35, 0.75, n.y);
		em = vec3(0.6, 0.9, 0.95) * c * 0.22 * smoothstep(0.0, 0.6, depth);
		alb = alb * vec3(0.8, 0.95, 1.0);
	}
	ALBEDO = alb;
	NORMAL_MAP = nm;
	ROUGHNESS = rough;
	EMISSION = em;
}
