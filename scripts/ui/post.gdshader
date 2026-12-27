shader_type canvas_item;
// DREAD post-processing: vignette, desaturation, film grain and a faint colour fringe. From HIGH up, also what a wide-screen
// lens does with a bright lamp: a faint streak to either side of it (only small, bright things: a white sky makes none).
// Driven every frame by Game (scaled by the visual-intensity accessibility setting).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float vignette = 0.25;
uniform float grain = 0.0;
uniform float desat = 0.0;
uniform float fringe = 0.0;
uniform float streak = 0.0;

vec3 at(vec2 p, float blur) {
	return textureLod(screen_tex, p, blur).rgb;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - 0.5;
	vec3 col;
	if (fringe > 0.001) {
		vec2 o = c * fringe * 0.012;
		col = vec3(at(uv + o, 0.0).r, at(uv, 0.0).g, at(uv - o, 0.0).b);
	} else {
		col = at(uv, 0.0);
	}
	if (streak > 0.0) {
		vec3 sum = vec3(0.0);
		vec3 around = at(uv, 6.0);
		for (int i = 1; i <= 7; i++) {
			float x = float(i) * float(i) * 0.0045 + 0.004;
			float w = 1.0 - float(i) / 8.0;
			for (float s = -1.0; s <= 1.0; s += 2.0) {
				vec2 p = uv + vec2(x * s, 0.0);
				if (p.x > 0.0 && p.x < 1.0) {
					sum += max(at(p, 2.0 + float(i) * 0.25) - vec3(0.62) - around * 0.5, vec3(0.0)) * w;
				}
			}
		}
		col += sum * vec3(0.6, 0.8, 1.0) * streak;
	}
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(lum), clamp(desat, 0.0, 1.0));
	float v = 1.0 - smoothstep(0.3, 0.85, length(c * vec2(1.15, 1.0))) * clamp(vignette, 0.0, 1.0);
	col *= v;
	float n = fract(sin(dot(uv * (1.0 + fract(TIME)), vec2(12.9898, 78.233))) * 43758.5453);
	col += (n - 0.5) * grain * 0.3;
	COLOR = vec4(col, 1.0);
}
