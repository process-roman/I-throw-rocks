// Frosted glass for UI panels: the scene behind, blurred (screen mipmaps) and tinted, in a rounded
// rectangle with a faint bright edge. `size` is the panel's size in pixels (set from script).
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.03, 0.08, 0.11, 0.55);
uniform vec2 size = vec2(100.0, 100.0);
uniform float radius = 28.0;
uniform float blur = 3.2;
uniform float edge = 0.14;

void fragment() {
	vec2 p = UV * size;
	float r = min(radius, min(size.x, size.y) * 0.5);
	vec2 q = abs(p - size * 0.5) - (size * 0.5 - vec2(r));
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
	float inside = 1.0 - smoothstep(-1.0, 0.5, d);
	vec3 bg = textureLod(screen_tex, SCREEN_UV, blur).rgb;
	vec3 col = mix(bg, tint.rgb, tint.a);
	// a soft highlight along the top and a thin bright rim
	col += vec3(1.0) * 0.05 * (1.0 - UV.y);
	col += vec3(1.0) * edge * (1.0 - smoothstep(0.0, 1.6, abs(d + 1.2)));
	COLOR = vec4(col, inside * COLOR.a);
}
