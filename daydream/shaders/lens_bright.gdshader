shader_type canvas_item;
// What's really bright in the picture (lamps, the sun on the sea, a window from a dark room), small. Then blurred, one way and the other.
render_mode unshaded, blend_disabled;
uniform sampler2D from : filter_linear, repeat_disable;
uniform vec2 px = vec2(0.004);
uniform float over = 0.86;

vec3 lit(vec2 p) {
	vec3 c = min(textureLod(from, p, 0.0).rgb, vec3(1.0)); c *= c; float m = max(c.r, max(c.g, c.b));
	return c / (1.0 - 0.86 * c) * smoothstep(over * over, 1.0, m);
}
void fragment() {
	vec3 s = lit(UV + px * vec2(-0.75, -0.75)) + lit(UV + px * vec2(0.75, -0.75)) + lit(UV + px * vec2(-0.75, 0.75)) + lit(UV + px * vec2(0.75, 0.75)) + lit(UV) * 2.0;
	COLOR = vec4(sqrt(s / 6.0 / 7.2), 1.0);
}
