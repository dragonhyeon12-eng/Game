shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D from : filter_linear, repeat_disable;
uniform vec2 way = vec2(0.01, 0.0);
void fragment() {
	vec3 s = vec3(0.0); float t = 0.0;
	for (int i = -5; i <= 5; i++) { float x = float(i); float w = exp(-x * x * 0.10) + 0.10; vec3 c = textureLod(from, UV + way * x, 0.0).rgb; s += c * c * w; t += w; }
	COLOR = vec4(sqrt(s / t), 1.0);
}
