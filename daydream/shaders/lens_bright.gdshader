shader_type canvas_item;
// What's brighter than white in the picture (lamps, signs, candles, the sun on the sea), small: the first of the pictures bloom is made from.
// Light is opened up from the eye's squeezed picture first, so a lamp counts for the seven times it is and a white wall for the one it is.
render_mode unshaded, blend_disabled;
uniform sampler2D from : filter_linear, repeat_disable;
uniform vec2 px = vec2(0.004);
uniform float over = 1.9;                               // where it starts, and how gently: in light, 1 is a white wall in good light
uniform float knee = 0.9;

vec3 lit(vec2 p) {
	vec3 c = min(textureLod(from, p, 0.0).rgb, vec3(1.0)); c *= c; c /= 1.0 - 0.86 * c; float m = max(c.r, max(c.g, c.b));
	float s = clamp(m - over + knee, 0.0, 2.0 * knee); s = s * s / (4.0 * knee + 1e-4); return c * max(s, m - over) / max(m, 1e-3);
}
// (each of the thirteen counts for less the brighter it is, so one bright dot doesn't flash as it crosses from one of ours to the next)
void fragment() {
	vec4 s = vec4(0.0);
	for (int i = 0; i < 9; i++) { vec2 o = vec2(float(i % 3 - 1), float(i / 3 - 1)) * 0.72; vec3 c = lit(UV + px * o); float w = (i == 4 ? 2.0 : 1.0) / (1.0 + 0.35 * max(c.r, max(c.g, c.b))); s += vec4(c, 1.0) * w; }
	COLOR = vec4(sqrt(s.rgb / s.a / 7.2), 1.0);
}
