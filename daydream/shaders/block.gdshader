shader_type spatial;
// The plain shapes the second half of the line is built from (scripts/blocks.gd). A shape's alpha says what it's made of; its UVs are metres.
// One light from one side, the sky from above, what's underfoot from below, and up to eight lamps.
render_mode unshaded, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 to_key = vec3(0.45, 0.80, 0.40);          // toward the light
uniform vec3 key = vec3(0.42, 0.40, 0.34);
uniform vec3 above = vec3(0.66, 0.69, 0.74);
uniform vec3 below = vec3(0.46, 0.44, 0.42);
uniform vec3 key2 = vec3(0.42, 0.40, 0.34);            // the same in the evening
uniform vec3 above2 = vec3(0.66, 0.69, 0.74);
uniform vec3 below2 = vec3(0.46, 0.44, 0.42);
uniform float outside = 0.0;                           // 1: clouds pass over
uniform float moss = 0.0;                              // how high it's climbed, in metres
uniform float moss_from = 0.0;                         // (counted from here)
uniform int lamps = 0;
uniform vec4 lamp_at[8];                               // where, and how far it reaches
uniform vec4 lamp_c[8];                                // what colour, and how bright now
uniform vec4 pool[3];                                  // water: its surface, then x0, x1, and how strong the light under it is (0: none)
uniform vec4 deep = vec4(0.36, 0.66, 0.66, 0.0);       // what the water does to things under it
varying vec3 at; varying vec3 n; varying vec4 tone;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize(MODEL_NORMAL_MATRIX * NORMAL); tone = COLOR;
}

float line(float x, float every, float half_, float soft) { float d = abs(fract(x / every + 0.5) - 0.5) * every; return 1.0 - smoothstep(half_, half_ + soft, d); }

void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD; float dist = length(to); int k = int(tone.a * 16.0 + 0.5); vec3 c = tone.rgb; vec2 u = UV; vec3 nn = normalize(n);
	float w = max(fwidth(u.x), fwidth(u.y)) * 0.8 + 0.0008; float sheen = 0.0;
	vec2 g = abs(nn.y) > 0.6 ? at.xz : abs(nn.x) > 0.6 ? at.zy : at.xy; vec3 t = texture(grain, g * 0.31).rgb; vec3 t2 = texture(grain, g * 0.043 + 0.2).rgb;
	float worn = 0.98 + (t.g - 0.5) * 0.07 + (t2.b - 0.4) * 0.15;
	if (k == 9) { ALBEDO = to_out(mix(c, haze.rgb, (1.0 - exp(-dist * haze.a)) * 0.75)); }
	else {
		if (k == 1 || k == 2) {                             // tiles: small ones, big ones
			float s = k == 1 ? 0.20 : 0.60, j = k == 1 ? 0.0028 : 0.0040; float fade = clamp(1.3 - w / s * 6.0, 0.0, 1.0); vec2 id = floor(u / s + 0.5 + vec2(0.0)); float r = hash1(id);
			float a = max(line(u.x + s * 0.5, s, j, w), line(u.y + s * 0.5, s, j, w)); c *= 1.0 + (r - 0.5) * 0.07 * fade; c = mix(c, c * 0.78, a * fade); sheen = 0.5;
		} else if (k == 3) { float v = fract(u.y / 0.17); c *= mix(1.0, mix(0.80, 1.05, smoothstep(0.0, 0.16 + w * 4.0, v)), clamp(1.6 - w * 14.0, 0.0, 1.0)) * (1.0 + (hash1(vec2(floor(u.y / 0.17), 3.0)) - 0.5) * 0.06); }
		else if (k == 4) { float row = floor(u.y / 0.085); vec2 q = vec2(u.x + mod(row, 2.0) * 0.12, u.y); float a = max(line(q.x, 0.24, 0.006, w), line(q.y, 0.085, 0.006, w)) * clamp(1.4 - w * 40.0, 0.0, 1.0); c *= 0.88 + hash1(vec2(floor(q.x / 0.24 + 0.5), row)) * 0.24; c = mix(c, vec3(0.74, 0.70, 0.66), a * 0.7); }
		else if (k == 5) { float a = texture(grain, (at.xz + at.yx * 0.7) * 1.35).g, b = texture(grain, at.zy * 0.42).b; c *= 0.52 + a * 0.62 + b * 0.32; }
		else if (k == 6) { vec3 m = texture(meadow, at.xz * 0.5).rgb * 2.0; c *= mix(vec3(1.0), m, clamp(1.1 - dist / 70.0, 0.35, 0.95)); worn = 0.80 + t2.g * 0.40; }
		else if (k == 7) { c *= 0.86 + t.r * 0.28; }
		else if (k == 8) { float row = floor(u.y / 0.16); float v = fract(u.y / 0.16), f = clamp(1.6 - w * 14.0, 0.0, 1.0); c *= mix(0.98, mix(0.72, 1.06, smoothstep(0.0, 0.20 + w * 5.0, v)), f) * (1.0 + (hash1(vec2(floor((u.x + mod(row, 2.0) * 0.13) / 0.26), row)) - 0.5) * 0.20 * f); }
		else if (k == 10) { vec3 r = reflect(to / max(dist, 0.001), nn); c = mix(c, mix(haze.rgb, vec3(1.0), 0.35), smoothstep(-0.25, 0.75, r.y) * 0.55); worn = 1.0; sheen = 0.9; }
		else if (k == 11) { worn = 0.94 + (texture(grain, g * vec2(0.9, 0.06)).g - 0.5) * 0.14; sheen = 0.8; }
		else if (k == 13) { float v = u.x / 0.14; c *= 0.90 + 0.16 * hash1(vec2(floor(v), 1.0)); c *= 1.0 - 0.45 * line(u.x, 0.14, 0.003, w) * clamp(1.4 - w * 30.0, 0.0, 1.0); worn *= 0.94 + (texture(grain, u * vec2(3.0, 0.22)).g - 0.5) * 0.30; }
		else if (k == 12) {                                 // a whole town of the same street: lawns, roads and lanes, 20 m by 26
			vec2 p = at.xz; float z = abs(fract(p.y / 26.0 + 0.5) - 0.5) * 26.0, x = abs(fract(p.x / 20.0 + 0.5) - 0.5) * 20.0, px = max(fwidth(p.x), fwidth(p.y));
			vec3 m = texture(meadow, p * 0.5).rgb * 2.0; vec3 lawn = c * mix(vec3(1.0), m, clamp(1.1 - dist / 70.0, 0.25, 0.95)) * (0.86 + t2.g * 0.30);
			vec3 walk = vec3(0.86, 0.83, 0.78) * (0.90 + t.g * 0.14) * (1.0 - 0.20 * line(p.x, 1.3, 0.012, px)), road = vec3(0.50, 0.50, 0.54) * (0.84 + t.r * 0.30);
			float lane = 1.0 - smoothstep(1.35, 1.35 + px + 0.03, x), walks = 1.0 - smoothstep(5.2, 5.2 + px + 0.03, z), way = 1.0 - smoothstep(3.5, 3.5 + px, z);
			c = mix(lawn, walk, max(walks, lane)); c = mix(c, vec3(0.72, 0.70, 0.67), (1.0 - smoothstep(3.66, 3.66 + px, z))); c = mix(c, road, way); c = mix(c, vec3(0.93, 0.92, 0.88), line(p.y, 26.0, 0.06, px) * step(0.5, fract(p.x / 5.0)) * 0.8); worn = 1.0;
		}
		if (moss > 0.0) {
			float h = at.y - moss_from, m = texture(grain, g * 0.12 + 0.4).b * 0.7 + t.g * 0.3; float a = smoothstep(0.0, 0.16, m * 1.25 - 0.22 - h / moss * 0.95 + (nn.y > 0.6 ? -0.30 : 0.0));
			vec3 green = mix(vec3(0.30, 0.42, 0.15), vec3(0.58, 0.70, 0.30), t.g * 0.8 + t2.g * 0.3); c = mix(c, green * (0.72 + t.r * 0.5), a * 0.92); sheen *= 1.0 - a;
		}
		c *= worn;
		float d = max(dot(nn, normalize(to_key)), 0.0); vec3 l = mix(mix(below, above, nn.y * 0.5 + 0.5) + key * d, mix(below2, above2, nn.y * 0.5 + 0.5) + key2 * d, dusk);
		if (outside > 0.5) { l *= clouded(at.xz); }
		for (int i = 0; i < lamps; i++) {
			vec3 o = lamp_at[i].xyz - at; float r = length(o), a = clamp(1.0 - r / lamp_at[i].w, 0.0, 1.0); l += lamp_c[i].rgb * lamp_c[i].a * a * a * (0.45 + 0.55 * max(dot(nn, o / max(r, 0.01)), 0.0));
		}
		c *= l;
		if (sheen > 0.0 && fine > 0.5) { float nv = clamp(dot(-to / max(dist, 0.001), nn), 0.0, 1.0); c = mix(c, haze.rgb, (0.03 + 0.97 * pow(1.0 - nv, 5.0)) * sheen * 0.55); }
		for (int i = 0; i < 3; i++) {                       // under water
			if (pool[i].w > 0.0 && at.y < pool[i].x && at.x > pool[i].y && at.x < pool[i].z) {
				float under = pool[i].x - at.y; vec2 q = at.xz * 0.55 + nn.xz * at.y; float a = texture(grain, q * 0.45 + vec2(TIME * 0.021, TIME * 0.013)).b, b = texture(grain, q.yx * 0.45 - vec2(TIME * 0.017, TIME * 0.011) + 0.37).b;
				float net = 1.0 - smoothstep(0.0, 0.075, abs(a - b)); c *= mix(vec3(1.0), deep.rgb, clamp(0.30 + under * 0.24, 0.0, 0.85)); c += net * net * pool[i].w * vec3(0.24, 0.30, 0.27) * exp(-under * 0.25) * (0.35 + 0.65 * max(nn.y, 0.0));
			}
		}
		ALBEDO = to_out(min(airy_to(c, to, dist), vec3(1.0)));
	}
}
