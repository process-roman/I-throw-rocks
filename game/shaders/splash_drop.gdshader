// Splash droplets (particles): a little quad turned to face the camera but stretched along the direction
// the drop is flying (the process material aligns the particle's Y axis to its velocity), so fast drops
// read as streaks. Gone once it falls back under the surface.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, world_vertex_coords, specular_schlick_ggx;

uniform float stretch = 3.0;
uniform vec3 tint : source_color = vec3(0.93, 0.97, 1.0);

varying vec3 v_center;
varying flat float v_rnd;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 up = normalize(MODEL_MATRIX[1].xyz);
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 view = normalize(CAMERA_POSITION_WORLD - o);
	vec3 side = cross(up, view);
	if (length(side) < 0.01) {
		side = vec3(1.0, 0.0, 0.0);
	}
	side = normalize(side);
	vec2 q = UV - 0.5;
	VERTEX = o + side * q.x * s + up * q.y * s * stretch;
	NORMAL = view;
	v_center = o;
	v_rnd = fract(sin(float(INSTANCE_ID) * 12.9898 + 4.1) * 43758.5453);
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float d = length(q);
	float body = 1.0 - smoothstep(0.5, 1.0, d);
	// a clear bead: darker, see-through body, a bright glint off-centre; some drops are white with air
	float glint = 1.0 - smoothstep(0.0, 0.32, length(q - vec2(-0.22, 0.3)));
	float rnd = v_rnd;
	float white = step(0.62, rnd);
	vec3 clear = vec3(0.42, 0.6, 0.68);
	ALBEDO = mix(clear, tint, white * 0.8 + glint * 0.5);
	EMISSION = tint * (glint * (0.5 + 0.5 * rnd) + 0.06 + white * 0.12);
	ROUGHNESS = 0.08;
	SPECULAR = 0.9;
	ALPHA = body * COLOR.a * mix(0.55, 0.92, max(white, glint)) * step(0.0, v_center.y);
}
