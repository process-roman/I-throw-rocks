// A splash crown: the thin sheet of water a rock throws up in a ring. The mesh is a tube (UV.x around,
// UV.y up). The vertex shader opens it into a flared crown, raises it, rags the rim into fingers and lets
// it fall back; the fragment shader shows a clear, dark sheet of water low down and white aerated water at the
// rim, and tears the sheet apart as it falls. Also used for the "mini nuke" dome (dome = 1).
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float age = 0.0;          // seconds since the impact (game time)
uniform float radius = 0.6;       // base radius when fully open (m)
uniform float height = 0.4;       // peak height (m)
uniform float rise = 0.15;        // seconds to the peak
uniform float flare = 0.6;        // how far the rim leans out per metre of height
uniform float fingers = 14.0;     // ragged points round the rim
uniform float seed = 0.0;
uniform float dome = 0.0;         // 1: a closed white dome instead of an open sheet
uniform float whiteness = 1.0;
uniform float foam_floor = 0.0;   // big splashes are white all over (so much air in them)

varying float v_h;
varying float v_alive;
varying vec3 v_wpos;

float shape(float x) {
	// up fast to the peak, then down again more slowly
	return x < 1.0 ? 1.0 - (1.0 - x) * (1.0 - x) : max(0.0, 1.0 - (x - 1.0) * (x - 1.0) * 0.35);
}

void vertex() {
	float u = UV.x;
	float v = UV.y;
	float a = u * TAU;
	float x = age / rise;
	float h = height * shape(x);
	float grow = 1.0 - exp(-age / (rise * 0.55));
	float n = texture(noise_tex, vec2(u * fingers / 32.0 + seed, seed * 0.37)).r;
	if (dome > 0.5) {
		// a white hump that swells up out of the water and then sinks
		float r = radius * (0.25 + 0.75 * grow);
		float el = v * 1.5707;
		float bump = 1.0 + 0.12 * (n - 0.5);
		VERTEX = vec3(cos(a) * cos(el) * r * bump, sin(el) * h * bump, sin(a) * cos(el) * r * bump);
		NORMAL = normalize(vec3(cos(a) * cos(el), sin(el) * 1.2, sin(a) * cos(el)));
	} else {
		float r0 = radius * (0.3 + 0.7 * grow);
		// the rim breaks into pointed fingers, unevenly
		float n3 = texture(noise_tex, vec2(u * fingers / 6.0 - seed, 0.5 + seed * 0.21)).r;
		float f = 0.5 + 0.5 * sin(a * fingers + n * 9.0 + n3 * 5.0 + seed);
		float hr = h * (0.5 + 0.5 * n + 0.2 * f * f * (0.4 + 0.9 * n3) + 0.25 * (n3 - 0.5));
		float y = v * hr;
		// leans out more towards the top (a crown, not a cylinder), with a slight wobble round the ring
		float r = r0 + flare * y * (0.6 + 0.8 * v) + 0.04 * radius * sin(a * 3.0 + seed * 10.0);
		VERTEX = vec3(cos(a) * r, y, sin(a) * r);
		NORMAL = normalize(vec3(cos(a), -flare * 0.6, sin(a)));
	}
	v_h = v;
	v_alive = 1.0 - smoothstep(1.4, 3.2, x);
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float x = age / rise;
	float n = texture(noise_tex, vec2(UV.x * 7.0 + seed, UV.y * 1.3 - age * 0.6)).r;
	float n2 = texture(noise_tex, vec2(UV.x * 23.0 - seed, UV.y * 3.0 + age * 0.3)).r;
	float n4 = texture(noise_tex, vec2(UV.x * 61.0 + seed, UV.y * 2.0 - age * 0.2)).r;
	// tears: holes open from the rim down once it starts falling
	float tear = clamp((x - 0.7) * 0.5, 0.0, 0.85);
	float keep = smoothstep(tear - 0.05, tear + 0.05, n * 0.45 + n2 * 0.25 + n4 * 0.3 + (1.0 - v_h) * 0.25);
	// a clear, glassy sheet: white (full of air) only at the torn rim, in streaks, and where it leaves the water
	float aer = pow(v_h, 2.6) * (0.6 + 0.7 * n2) + smoothstep(0.62, 0.9, n4) * 0.45 * v_h;
	aer = max(aer, (1.0 - smoothstep(0.0, 0.14, v_h)) * 0.55);
	aer = max(aer, foam_floor * (0.55 + 0.7 * n2) * (0.6 + 0.4 * n));
	aer = clamp(aer, 0.0, 1.0) * whiteness;
	float base = mix(0.45, 0.95, smoothstep(0.0, 0.8, aer));
	if (dome > 0.5) {
		aer = clamp(0.75 + 0.35 * n2, 0.0, 1.0);
		keep = smoothstep(tear - 0.08, tear + 0.08, n);
		base = 0.92;
	}
	// the sheet is rippled and streaky, not smooth: break up the normal so the sky reflects in streaks
	NORMAL = normalize(NORMAL + (vec3(n4, n2, n) - 0.5) * vec3(0.9, 0.5, 0.6));
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	ALBEDO = vec3(0.92, 0.96, 1.0) * aer;
	// the water behind, bent and a touch brighter, plus a sheen at grazing angles
	EMISSION = vec3(0.03, 0.13, 0.17) * (1.0 - aer) + vec3(0.75, 0.88, 0.95) * fres * 0.4 * (1.0 - aer) + vec3(0.8, 0.9, 1.0) * aer * 0.15;
	ROUGHNESS = mix(0.06, 0.5, aer);
	SPECULAR = 0.4;
	base = max(base, fres * 0.5 * (1.0 - step(0.5, dome)));
	ALPHA = base * keep * v_alive * smoothstep(-0.02, 0.03, v_wpos.y);
}
