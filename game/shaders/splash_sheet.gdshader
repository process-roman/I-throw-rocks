// Thin sheets of water (the crown and the column): streaky noise cuts ragged holes that grow toward
// the ends, so the mesh reads as torn water instead of a solid cup.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float fade = 1.0;
uniform float seed = 0.0;
uniform float rag = 0.3;   // 0 = mostly solid, 1 = mostly holes

void fragment() {
	float n = texture(noise_tex, vec2(UV.x * 4.0 + seed, UV.y * 0.5 + seed * 0.37)).r;
	float ends = abs(UV.y - 0.5) * 2.0;
	float t = rag + 0.35 * ends * ends;
	float a = smoothstep(t - 0.07, t + 0.07, n);
	ALBEDO = vec3(0.90, 0.95, 1.0);
	ROUGHNESS = 0.12;
	SPECULAR = 0.7;
	RIM = 0.4;
	ALPHA = a * fade * 0.85;
}
