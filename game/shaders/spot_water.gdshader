// Clear lake water. Looks into the scene behind the surface (screen + depth textures) and absorbs light
// along the view ray, red first, so the shelf under the cliff glows turquoise and deep water goes blue.
// The sky reflection comes from the engine's specular (ALBEDO is black; what you see through the
// water goes in EMISSION). Impacts add expanding ripple rings, a white aerated bubble cloud and foam.
// Seen from below (the underwater shot) it turns into a bright, wobbling ceiling.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, specular_schlick_ggx, shadows_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D wave_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D wave_b : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_noise : filter_linear_mipmap, repeat_enable;

uniform vec3 absorb = vec3(0.42, 0.075, 0.05);        // per metre, red goes first
uniform vec3 scatter_color : source_color = vec3(0.015, 0.11, 0.19);
uniform vec3 aerated_color : source_color = vec3(0.62, 0.86, 0.9);
uniform vec3 bubble_color : source_color = vec3(0.2, 0.62, 0.64);   // settling bubbles under the surface: turquoise
uniform vec3 foam_color : source_color = vec3(0.95, 0.98, 1.0);
uniform float refraction = 0.035;
uniform float path_scale = 1.8;
uniform float chop = 1.0;
uniform float now = 0.0;
uniform vec4 ripples[16];      // x, z, start time, strength (0 = unused)

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 scene_pos(vec2 uv, float depth, mat4 inv_proj, mat4 inv_view) {
	vec4 ndc = vec4(uv * 2.0 - 1.0, depth, 1.0);
	vec4 v = inv_proj * ndc;
	v.xyz /= v.w;
	return (inv_view * vec4(v.xyz, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec3 na = texture(wave_a, p * 0.055 + vec2(now * 0.011, now * 0.007)).xyz * 2.0 - 1.0;
	vec3 nb = texture(wave_b, p * 0.19 - vec2(now * 0.017, -now * 0.012)).xyz * 2.0 - 1.0;
	vec3 nc = texture(wave_b, p * 0.6 + vec2(now * 0.03, now * 0.021)).xyz * 2.0 - 1.0;
	vec2 tilt = (na.xy * 0.9 + nb.xy * 0.55 + nc.xy * 0.25) * 0.13 * chop;

	float aer = 0.0;     // white water from a splash: bubbles under the surface
	float foam = 0.0;    // surface foam on the ring crests
	float fresh = 0.0;   // how much of the white water is fresh (white) rather than settling (turquoise)
	for (int i = 0; i < 16; i++) {
		vec4 r = ripples[i];
		if (r.w <= 0.0) {
			continue;
		}
		float age = now - r.z;
		if (age < 0.0 || age > 22.0) {
			continue;
		}
		vec2 d2 = p - r.xy;
		float d = length(d2);
		vec2 dir = d2 / max(d, 0.001);
		float s = r.w;                                   // ~0.3 pebble .. 4 boulder
		// capillary-gravity rings: a train of waves whose front moves out and spreads
		float front = age * (1.6 + s * 0.9);
		float width = 0.6 + age * (0.5 + s * 0.15);
		float env = exp(-pow((d - front * 0.75) / width, 2.0)) * s * exp(-age * 0.22) / (1.0 + d * 0.12);
		float k = 6.0 / (1.0 + age * 0.35);
		float ph = k * (d - front);
		// the rings show up in the reflections (the tilt), not as paint: only a little foam rides them,
		// and only close to the splash
		tilt += dir * cos(ph) * env * 0.55;
		// the bubble cloud: bursts out white, spreads, then settles into a turquoise patch and fades.
		// Its outline is ragged at a large scale only (fine noise on the outline reads as a ring of dots).
		float rad = (0.1 + s * 0.5) * (1.0 - exp(-age * 2.2)) + age * 0.05 * s;
		float n = texture(foam_noise, d2 * 0.16 + vec2(r.z * 3.1, age * 0.03)).r;
		float n2 = texture(foam_noise, d2 * 0.6 + vec2(-r.z * 1.7, age * 0.08)).r;
		foam += env * smoothstep(0.7, 1.0, sin(ph)) * 0.08 * exp(-age * 0.9) * smoothstep(rad * 2.5, rad, d) * n;
		float edge = d + (n - 0.5) * rad * 1.1;
		float cloud = smoothstep(rad * 1.25, rad * 0.35, edge);
		float fade = exp(-age * (0.6 / (0.55 + s * 0.3)));
		float a_i = cloud * fade * clamp(s * 0.8 - 0.1, 0.0, 1.0) * (0.7 + 0.45 * n2);
		aer = max(aer, a_i);
		fresh = max(fresh, a_i * exp(-age * 1.4));
		// white foam where the crown fell back, only for a moment
		float rim = exp(-pow((edge - rad) / (0.08 + rad * 0.18), 2.0));
		foam += rim * fade * exp(-age * 1.5) * smoothstep(0.05, 0.35, age) * smoothstep(0.4, 0.75, n2) * 0.5;
	}

	vec3 n_world = normalize(vec3(-tilt.x, 1.0, -tilt.y));
	if (!FRONT_FACING) {
		n_world = -n_world;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);

	// refraction: bend the view of what's behind, but never pull in things in front of the water
	vec2 off = tilt * refraction * 4.0;
	vec2 uv = SCREEN_UV + off;
	float raw = texture(depth_tex, uv).r;
	vec3 behind = scene_pos(uv, raw, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	if (FRONT_FACING && behind.y > world_pos.y) {
		uv = SCREEN_UV;
		raw = texture(depth_tex, uv).r;
		behind = scene_pos(uv, raw, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	}
	vec3 seen = textureLod(screen_tex, uv, 0.0).rgb;
	// the light that lit the floor came down through the water too: roughly double the path
	float thick = distance(behind, world_pos) * path_scale;
	if (raw <= 0.00001) {
		thick = 200.0;   // nothing behind: open sky (from below) or infinite depth
	}

	vec3 col;
	if (FRONT_FACING) {
		vec3 trans = exp(-absorb * thick);
		col = seen * trans + scatter_color * (1.0 - trans);
		float a = clamp(aer, 0.0, 1.0);
		float wht = clamp(fresh / max(aer, 0.001), 0.0, 1.0);
		vec3 bub = mix(bubble_color, aerated_color, wht);
		col = mix(col, bub * (0.55 + 0.45 * trans.g), a * mix(0.6, 0.88, wht));
		float f = clamp(foam, 0.0, 1.0);
		col = mix(col, foam_color, f);
		ALBEDO = vec3(0.0);
		EMISSION = col;
		ROUGHNESS = mix(0.02, 0.6, max(a * 0.6, f));
		SPECULAR = 0.5;
	} else {
		// from below: straight up, inside Snell's window (48.6° round the vertical), you see the bright sky
		// through the wobbling surface; further out the surface is a dim mirror of the water below
		vec3 vdir = normalize(world_pos - CAMERA_POSITION_WORLD);
		float window = smoothstep(0.6, 0.74, vdir.y + (tilt.x + tilt.y) * 0.12);
		vec3 sky = seen * 1.2 + vec3(0.25, 0.45, 0.5) * (1.0 + tilt.x * 2.0);
		vec3 mirror = vec3(0.03, 0.17, 0.21) * (1.0 + tilt.y * 1.5) + vec3(0.1, 0.25, 0.28) * smoothstep(0.35, 0.6, vdir.y);
		col = mix(mirror, sky, window) + aerated_color * clamp(aer, 0.0, 1.0) * 0.9 + foam_color * clamp(foam, 0.0, 1.0) * 0.4;
		ALBEDO = vec3(0.0);
		EMISSION = col;
		ROUGHNESS = 0.3;
		SPECULAR = 0.0;
	}
	ALPHA = 1.0;
}
