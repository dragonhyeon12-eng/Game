shader_type canvas_item;
// The air itself, second half: each sheet added on to all the ones in front of it, so a surface only has to ask about its own distance. That's the top
// five eighths of the picture. Under it, on the left: the water round your feet, seen from above, with the rings your steps have made in it.
render_mode unshaded, blend_disabled;
uniform sampler2D from : filter_linear, repeat_disable;
uniform float some = 0.0;                               // is there any mist?
uniform vec4 around_ = vec4(0.0, 0.0, 14.0, 0.0);       // the water: from where, how many metres of it
uniform vec4 rings[24];                                 // where, how long ago, how hard
uniform int many = 0;
const float DEEP = 0.625;

void fragment() {
	if (UV.y < DEEP) {
		if (some < 0.5) { COLOR = vec4(0.0, 0.0, 0.0, 1.0); }
		else {
			vec2 u = vec2(UV.x, UV.y / DEEP) * 4.0, tile = floor(u), p = fract(u); int k = int(tile.x + tile.y * 4.0 + 0.5); vec3 sum = vec3(0.0); float left = 1.0;
			for (int i = 0; i <= k; i++) { vec4 s = textureLod(from, (vec2(float(i % 4), float(i / 4)) + p) * 0.25, 0.0); vec3 l = s.rgb * s.rgb; l /= 1.0 - 0.86 * l; sum += l * (left * s.a); left *= 1.0 - s.a; }
			COLOR = vec4(sqrt(sum / (1.0 + 0.86 * sum)), left);
		}
	} else {
		vec2 g = vec2(0.0), p = around_.xy + vec2(UV.x / 0.375, (UV.y - DEEP) / 0.375) * around_.z;
		for (int i = 0; i < many; i++) {
			vec2 o = p - rings[i].xy; float r = length(o), t = rings[i].z, front = 0.10 + t * 0.62, wide = 0.10 + t * 0.085, x = (r - front) / wide; if (abs(x) > 3.0) { continue; }
			float h = rings[i].w * exp(-x * x - t * 0.95) / (0.55 + r * 0.9); g += o / max(r, 0.02) * h * cos((r - front) * 46.0 / (1.0 + t * 0.35));          // (long waves get ahead of short ones: they spread as they go)
		}
		COLOR = vec4(clamp(g * 0.5 + 0.5, 0.0, 1.0), 0.0, 1.0);
	}
}
