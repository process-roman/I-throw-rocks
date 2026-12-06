// A shaft of sunlight under water: a tall additive strip, bright near the surface and fading with depth,
// gently shimmering. Only shown during the underwater shot.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform float now = 0.0;
uniform float strength = 0.08;
uniform float seed = 0.0;

void fragment() {
	float across = pow(sin(UV.x * 3.14159), 3.0);
	float down = pow(1.0 - UV.y, 1.6);
	float flick = 0.65 + 0.35 * sin(now * 0.9 + seed * 5.0 + UV.y * 3.0);
	ALBEDO = vec3(0.55, 0.88, 0.95) * strength * across * across * down * flick;
}
