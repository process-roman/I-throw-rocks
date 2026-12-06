// An air bubble under water (particles): a camera-facing disc that is see-through in the middle with a
// bright rim and a highlight, like the silvery bubbles in underwater footage.
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;

uniform vec3 tint : source_color = vec3(0.82, 0.96, 1.0);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(s, 0.0, 0.0, 0.0), vec4(0.0, s, 0.0, 0.0), vec4(0.0, 0.0, s, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float d = length(q);
	float rim = smoothstep(0.6, 0.9, d) * (1.0 - smoothstep(0.9, 1.0, d));
	float hi = 1.0 - smoothstep(0.0, 0.28, length(q - vec2(-0.32, -0.36)));
	float body = 1.0 - smoothstep(0.92, 1.0, d);
	ALBEDO = tint * (0.35 + rim * 0.9 + hi * 1.2);
	ALPHA = clamp(rim * 0.85 + hi * 0.9 + body * 0.14, 0.0, 1.0) * COLOR.a;
}
