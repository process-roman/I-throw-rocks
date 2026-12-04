// Water plane: two scrolling normal maps, analytic ripple rings from up to 24 impacts (they
// interfere where they overlap), foam patches that linger after a splash, and a golden ripple for a
// perfect throw. Normals only, no vertex displacement, so one big flat plane is enough.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, specular_schlick_ggx;

uniform vec3 deep_color : source_color = vec3(0.04, 0.20, 0.28);
uniform vec3 shallow_color : source_color = vec3(0.10, 0.36, 0.42);
uniform vec3 foam_color : source_color = vec3(0.94, 0.97, 1.0);
uniform vec3 gold_color : source_color = vec3(1.0, 0.78, 0.25);
uniform float clarity = 0.0;   // 0 = opaque sea, 1 = very clear (the bottom shows through)
uniform float chop = 1.0;      // strength of the small waves
uniform float now = 0.0;       // game time, so slow motion slows the ripples too
uniform sampler2D wave_a : filter_linear_mipmap, repeat_enable;
uniform sampler2D wave_b : filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_noise : filter_linear_mipmap, repeat_enable;
uniform vec4 ripples[24];      // x, z, start time, strength (0 = unused)
uniform float ripple_gold[24];

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec3 na = texture(wave_a, p * 0.045 + vec2(now * 0.006, now * 0.004)).xyz * 2.0 - 1.0;
	vec3 nb = texture(wave_b, p * 0.13 - vec2(now * 0.011, -now * 0.007)).xyz * 2.0 - 1.0;
	vec2 tilt = (na.xy + nb.xy * 0.6) * 0.18 * chop;
	float foam = 0.0;
	float gold = 0.0;
	for (int i = 0; i < 24; i++) {
		vec4 r = ripples[i];
		if (r.w <= 0.0) {
			continue;
		}
		float age = now - r.z;
		if (age < 0.0 || age > 18.0) {
			continue;
		}
		vec2 d2 = p - r.xy;
		float d = length(d2);
		vec2 dir = d2 / max(d, 0.001);
		float front = age * (1.4 + r.w * 0.8);
		float width = 0.5 + age * 0.45;
		float env = exp(-pow((d - front * 0.8) / width, 2.0)) * r.w * exp(-age * 0.28) / (1.0 + d * 0.15);
		float k = 4.5 / (1.0 + age * 0.25);   // rings spread apart as they travel
		float ph = k * (d - front);
		tilt += dir * cos(ph) * env * 0.9;
		gold += ripple_gold[i] * env * max(sin(ph), 0.0) * 2.0;
		float fr = 0.3 + r.w * 0.9 + age * 0.12;
		foam += r.w * exp(-d * d / (fr * fr)) * pow(clamp(1.0 - age / 18.0, 0.0, 1.0), 2.0);
	}
	vec3 n = normalize(vec3(-tilt.x, 1.0, -tilt.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fn = texture(foam_noise, p * 0.35 + vec2(now * 0.01)).r;
	float foam_amt = smoothstep(0.35, 0.9, foam * (0.4 + fn));
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - world_pos);
	float fres = pow(1.0 - clamp(dot(n, view_dir), 0.0, 1.0), 4.0);
	vec3 col = mix(shallow_color, deep_color, clamp(fres * 1.4, 0.0, 1.0));
	float g = clamp(gold, 0.0, 1.0);
	col = mix(col, gold_color, g * 0.8);
	ALBEDO = mix(col, foam_color, foam_amt);
	ROUGHNESS = mix(0.05, 0.85, foam_amt);
	SPECULAR = 0.6;
	EMISSION = gold_color * g * 0.7;
	ALPHA = clamp(mix(1.0, 0.45, clarity) + fres * clarity + foam_amt + g, 0.0, 1.0);
}
