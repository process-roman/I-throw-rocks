// The air cavity a fast rock drags down behind it, seen from under water: a long pocket from the surface
// to the rock that looks like quicksilver (light bounces off the inside of the air). The mesh is a lathe
// (UV.y = 0 at the surface, 1 at the rock); the shader shapes it between `top` and `bottom`, and pinches
// its waist shut ("deep seal") as `pinch` goes to 1.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 top = vec3(0.0);
uniform vec3 bottom = vec3(0.0, -1.0, 0.0);
uniform float radius = 0.2;
uniform float pinch = 0.0;
uniform float pinch_at = 0.45;
uniform float age = 0.0;

void vertex() {
	float v = UV.y;
	float a = UV.x * TAU;
	vec3 axis = bottom - top;
	vec3 dir = normalize(axis + vec3(0.0, -0.0001, 0.0));
	vec3 side = normalize(cross(dir, abs(dir.y) > 0.95 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	vec3 side2 = cross(dir, side);
	float r = radius * pow(max(1.0 - v, 0.0), 0.45) * (0.55 + 0.45 * smoothstep(0.0, 0.12, v));
	r *= mix(1.0, smoothstep(0.0, 0.3, abs(v - pinch_at)), pinch);
	float n = texture(noise_tex, vec2(UV.x * 3.0, v * 2.0 - age * 3.0)).r;
	r *= 0.85 + 0.3 * n;
	vec3 c = top + axis * v;
	VERTEX = c + (side * cos(a) + side2 * sin(a)) * r;
	NORMAL = normalize(side * cos(a) + side2 * sin(a));
}

void fragment() {
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	vec3 refr = textureLod(screen_tex, SCREEN_UV - NORMAL.xy * 0.05, 0.0).rgb;
	float n = texture(noise_tex, vec2(UV.x * 5.0, UV.y * 4.0 - age * 2.0)).r;
	vec3 silver = vec3(0.78, 0.93, 0.97) * (0.75 + 0.5 * n);
	// see-through in the middle, mirror-bright at the edges
	ALBEDO = vec3(0.0);
	EMISSION = mix(refr * 1.15, silver, 0.15 + 0.75 * fres);
	ROUGHNESS = 0.1;
	SPECULAR = 0.8;
	ALPHA = mix(0.45, 0.95, fres);
}
