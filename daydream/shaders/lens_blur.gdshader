shader_type canvas_item;
// Bloom, one size to the next. Down: half as big, a little softer each time. Up: what's in the smaller one spread back out, and this size's own added.
render_mode unshaded, blend_disabled;
uniform sampler2D from : filter_linear, repeat_disable;
uniform sampler2D own : filter_linear, repeat_disable, hint_default_black;
uniform vec2 px = vec2(0.01);                           // one dot of `from`
uniform float up = 0.0;
uniform float wide = 0.5;                               // how much of the sum is from the smaller ones

vec3 at_(vec2 p) { vec3 c = textureLod(from, p, 0.0).rgb; return c * c; }
void fragment() {
	vec3 s;
	if (up < 0.5) {
		s = at_(UV) * 0.20 + (at_(UV + px * vec2(-1.0, -1.0)) + at_(UV + px * vec2(1.0, -1.0)) + at_(UV + px * vec2(-1.0, 1.0)) + at_(UV + px)) * 0.14 + (at_(UV + px * vec2(-2.0, 0.0)) + at_(UV + px * vec2(2.0, 0.0)) + at_(UV + px * vec2(0.0, -2.0)) + at_(UV + px * vec2(0.0, 2.0))) * 0.06;
	} else {
		s = at_(UV) * 0.25 + (at_(UV + px * vec2(-1.0, 0.0)) + at_(UV + px * vec2(1.0, 0.0)) + at_(UV + px * vec2(0.0, -1.0)) + at_(UV + px * vec2(0.0, 1.0))) * 0.125 + (at_(UV + px * vec2(-1.0, -1.0)) + at_(UV + px * vec2(1.0, -1.0)) + at_(UV + px * vec2(-1.0, 1.0)) + at_(UV + px)) * 0.0625;
		vec3 o = textureLod(own, UV, 0.0).rgb; s = mix(o * o, s, wide);
	}
	COLOR = vec4(sqrt(s), 1.0);
}
