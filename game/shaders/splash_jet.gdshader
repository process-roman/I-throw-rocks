// The jet that shoots up out of the middle of a splash after the cavity collapses (a Worthington jet; for
// big rocks a thick column). The mesh is a lathe (UV.y = 0 at the base, 1 at the rounded tip); this shader
// raises it and lets it fall back. Clear water with white streaks, whiter towards the top.
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, specular_schlick_ggx;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float age = 0.0;
uniform float delay = 0.3;        // the jet comes up this long after the impact
uniform float duration = 0.8;     // up and back down
uniform float peak = 1.0;         // metres
uniform float width = 0.1;        // base radius
uniform float seed = 0.0;

varying float v_h;
varying float v_on;
varying vec3 v_wpos;

void vertex() {
	float tau = (age - delay) / duration;
	float up = clamp(tau, 0.0, 1.0);
	float h = peak * 4.0 * up * (1.0 - up);
	// the column thins as it rises and its base drains away as it falls
	float w = width * mix(1.0, 0.55, up) * (0.6 + 0.4 * smoothstep(0.0, 0.2, tau));
	float v = UV.y;
	float a = UV.x * TAU;
	float tip = sqrt(max(0.0, 1.0 - pow(max(0.0, (v - 0.82) / 0.18), 2.0)));
	float wob = 1.0 + 0.12 * sin(v * 9.0 + age * 6.0 + seed * 7.0 + a * 2.0);
	float r = w * mix(1.0, 0.5, v) * tip * wob;
	VERTEX = vec3(cos(a) * r, v * max(h, 0.001), sin(a) * r);
	NORMAL = normalize(vec3(cos(a), 0.3 * (1.0 - tip) + 0.1, sin(a)));
	v_h = v;
	v_on = step(0.0, tau) * step(tau, 1.0) * smoothstep(0.0, 0.05, h);
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float streak = texture(noise_tex, vec2(UV.x * 5.0 + seed, UV.y * 0.6 - age * 1.5)).r;
	float aer = clamp(0.1 + 0.55 * v_h * v_h + 0.4 * (streak - 0.5), 0.0, 1.0);
	ALBEDO = vec3(0.9, 0.95, 1.0) * aer;
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	EMISSION = vec3(0.03, 0.13, 0.17) * (1.0 - aer) + vec3(0.75, 0.88, 0.95) * fres * 0.35 * (1.0 - aer);
	ROUGHNESS = mix(0.04, 0.45, aer);
	SPECULAR = 0.7;
	ALPHA = mix(0.5, 0.92, aer) * v_on * smoothstep(-0.02, 0.04, v_wpos.y);
}
