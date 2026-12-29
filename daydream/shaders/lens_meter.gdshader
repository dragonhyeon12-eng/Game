shader_type canvas_item;
// How bright the picture is, more or less, following slowly (as eyes do). Two of these take turns, each reading the other. 16 bits in two halves.
render_mode unshaded, blend_disabled;
uniform sampler2D from : filter_linear, repeat_disable;
uniform sampler2D before : filter_nearest, repeat_disable;
uniform float rate = 0.02;
void fragment() {
	float s = 0.0;
	for (int i = 0; i < 48; i++) { vec2 p = vec2(fract(float(i) * 0.754878), fract(float(i) * 0.569840)); p = 0.5 + (p - 0.5) * 0.86; s += dot(textureLod(from, p, 0.0).rgb, vec3(0.3, 0.59, 0.11)); }
	vec2 m = texture(before, vec2(0.5)).rg; float was = floor(m.r * 255.0 + 0.5) / 255.0 + m.g / 255.0;
	float v = clamp(mix(was, s / 48.0, rate), 0.0, 0.995); float hi = floor(v * 255.0) / 255.0;
	COLOR = vec4(hi, (v - hi) * 255.0, 0.0, 1.0);
}
