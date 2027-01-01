shader_type spatial;
// Out of the train's windows: country. Everything is worked out where it really is (a field, a wood 180 m away, trees at 85 and 36, a wire at 9),
// so near things rush and far things hardly move. The trees, the clouds and the grass are photographs of modelled ones.
render_mode unshaded, shadows_disabled, cull_disabled, world_vertex_coords;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/around.gdshaderinc"
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/growing.gdshaderinc"
uniform float ahead = 0.0;                             // 1, -1: out of the front or back window instead
uniform float speed_ = 15.0;                            // how fast, for how much things smear
uniform vec3 sky_top = vec3(0.36, 0.56, 0.84);
uniform vec3 sky_mid = vec3(0.70, 0.80, 0.91);
uniform vec3 sky_low = vec3(0.98, 0.87, 0.76);
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D meadow : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cloud_a : filter_linear_mipmap, repeat_disable, hint_default_transparent;
uniform sampler2D cloud_b : filter_linear_mipmap, repeat_disable, hint_default_transparent;
uniform float night = 0.0;                             // 1: there's no moon, and somebody's standing out there
uniform float flowers = 0.0;                           // 1: on the way to the eighth stop they're taller than the train
const float LOW = 1.15;                                // the ground's this far under the carriage's floor
varying vec3 at;

void vertex() { at = VERTEX; }

float ridge(float x, float s) { return sin(x + s) * 0.50 + sin(x * 2.3 + s * 3.0) * 0.27 + sin(x * 5.1 + s) * 0.10 + sin(x * 11.7 + s * 5.0) * 0.035; }
vec3 far_off(vec3 c, float d) { return mix(c, mix(sky_mid, sky_low, 0.62), 1.0 - exp(-d / 900.0)); }

// Trees come in clumps, with open field between: how many are missing just here.
float thin(float cell, float every, float gaps) { return gaps * (1.0 + 0.95 * sin(cell * every * 0.021 + gaps * 9.0) * sin(cell * every * 0.0093 + 2.0) * 1.6); }

// A row of trees `D` metres out: one to every so many metres, each its own size, some missing.
vec4 row(float a, float b, float go, float eye, float D, float every, float seed, float gaps, float px, int kind) {
	float z = b * D + go, y = eye + LOW + a * D; if (y < 0.0 || y > 14.5) { return vec4(0.0); }
	float cell = floor(z / every), r = hash1(vec2(cell, seed)); if (r < thin(cell, every, gaps)) { return vec4(0.0); }
	float r2 = fract(r * 57.31), r3 = fract(r * 19.17), size = 12.0 * mix(0.72, 1.16, r2); float x = (z - (cell + 0.5 + (r3 - 0.5) * max(0.0, 1.0 - size / every)) * every) / size;
	int k = kind >= 0 ? kind : int(fract(r * 91.7) * 7.0); k = k >= 6 ? 7 : k == 4 ? 0 : k == 2 ? (r2 > 0.5 ? 2 : 1) : k; if (fract(r * 33.3) > 0.5) { x = -x; }
	vec4 t = grown(k, vec2(x + 0.5, y / size + 0.008), log2(max(px * D / size * 512.0, 1.0)) - 0.35);
	t.a = smoothstep(0.30, 0.70, t.a); t.rgb *= mix(0.86, 1.10, r3) * mix(0.72, 1.0, smoothstep(0.0, 0.25, y / size)); return t;
}

// People in the field, facing the line. One to every forty metres or so; you only see them against the sky, or when your lamp gets that far.
float standing(float a, float b, float go, float eye) {
	float all = 0.0;
	for (int i = 0; i < 3; i++) {
		float D = 11.0 + 13.0 * float(i), z = b * D + go, y = eye + 1.05 + a * D, every = 31.0 + 17.0 * float(i), cell = floor(z / every), r = hash1(vec2(cell, 40.0 + float(i))); if (r < 0.35) { continue; }
		float x = z - (cell + 0.3 + r * 0.4) * every, h = 1.62 + r * 0.35, w = 0.02 + D * 0.0016; float body = smoothstep(w, -w, abs(x) - mix(0.15, 0.24, smoothstep(0.3, 1.32, y)) * smoothstep(h * 0.90, h * 0.80, y) - 0.02) * step(y, h * 0.87); float head = smoothstep(w, -w, length(vec2(x * 1.15 - 0.03 * sin(r * 40.0), y - h * 0.94)) - 0.115); all = max(all, max(body, head) * (1.0 - 0.22 * float(i)));
	}
	return all;
}

void fragment() {
	vec3 e = CAMERA_POSITION_WORLD; vec3 d = at - e; bool on = ahead == 0.0;
	float deep = on ? abs(d.x) : abs(d.z), a = d.y / deep, b = (on ? d.z : d.x) / deep;          // how high, how far along: as slopes
	float w = 0.0009 + fwidth(a), px = max(fwidth(a), 0.0008), side = on ? sign(d.x) : 0.0, go = on ? gone : 210.0 * ahead;
	vec3 v = normalize(d); float sun = max(dot(v, sun_day), 0.0), front = on ? side : 0.3;                        // (the sun's on the right: that side's lit from behind)
	// ---- sky, and two heights of cloud
	float up = clamp(a, 0.0, 1.6); vec3 c = mix(sky_low, sky_mid, smoothstep(0.0, 0.26, up)); c = mix(c, sky_top, smoothstep(0.16, 1.0, up));
	if (a > 0.03 && fine > 0.5) { float h = max(a, 0.02); vec2 q = vec2(b, 1.0) / (h + 0.16); float s = textureLod(grain, q * vec2(0.055, 0.15) + vec2(go * 0.00005, 0.0), 1.0).b * 0.65 + textureLod(grain, q * vec2(0.16, 0.42) + 0.3, 1.0).b * 0.35; c = mix(c, vec3(1.0, 0.97, 0.94), smoothstep(0.42, 0.85, s) * 0.42 * smoothstep(0.03, 0.25, a)); }
	if (a > 0.05) {
		for (int i = 0; i < (fine > 0.5 ? 2 : 1); i++) {
			float far = i == 0 ? 1500.0 : 900.0, every = i == 0 ? 1.15 : 1.9; float x = b + go / far + side * 0.7 + float(i) * 0.4, n = floor(x / every), r = hash1(vec2(n, 5.0 + float(i))); if (r < 0.22) { continue; }
			float wide = mix(0.50, 0.95, fract(r * 7.7)) * (i == 0 ? 0.8 : 1.5); vec2 q = vec2((x - (n + 0.5) * every) / wide, (a - (i == 0 ? 0.19 : 0.46) - fract(r * 3.1) * 0.10) / (wide * 0.56)); if (abs(q.x) > 0.49 || abs(q.y) > 0.49) { continue; }
			vec2 uv = vec2(fract(r * 13.0) > 0.5 ? q.x + 0.5 : 0.5 - q.x, 0.5 - q.y); vec4 t = i == 0 ? textureLod(cloud_a, uv, log2(max(px / wide * 512.0, 1.0))) : textureLod(cloud_b, uv, log2(max(px / wide * 512.0, 1.0)));
			c = mix(c, mix(t.rgb, sky_low, 0.30 - 0.18 * float(i)), t.a * 0.90);
		}
	}
	c += beam.rgb * (pow(sun, 24.0) * 0.30 + pow(sun, 4.0) * 0.10);
	// ---- mountains, then the hills in front of them: woods and fields on them, and the light from one side
	float x1 = b + go / 2600.0 + side * 2.0, x2 = b + go / 700.0 + side;
	float h1 = 0.125 + ridge(x1 * 1.7, 1.0) * 0.075 + (textureLod(grain, vec2(x1 * 0.8, 0.31), 1.0).g - 0.5) * 0.010, l1 = ridge(x1 * 1.7 + 0.05, 1.0) - ridge(x1 * 1.7 - 0.05, 1.0);
	if (a < h1 + w) { vec3 m = mix(vec3(0.40, 0.49, 0.46), vec3(0.47, 0.54, 0.44), clamp(0.5 + l1 * 3.0 + (textureLod(grain, vec2(x1 * 1.1 + a, a * 2.6), 1.5).b - 0.5) * 1.6, 0.0, 1.0)); c = mix(c, mix(far_off(m, 1250.0), sky_low, 0.20 * smoothstep(0.10, 0.0, a)), smoothstep(h1 + w, h1 - w, a)); }
	float t2 = textureLod(grain, vec2(x2 * 2.6, 0.7), 0.5).g, h2 = 0.048 + ridge(x2 * 1.5, 4.0) * 0.040, wood2 = smoothstep(0.44, 0.54, textureLod(grain, vec2(x2 * 0.22, a * 1.1 + 0.2), 1.0).b); h2 += (t2 * 0.5 + 0.5) * 0.013 * wood2;
	if (a < h2 + w) {
		float k = clamp((h2 - a) * 14.0, 0.0, 1.0); vec3 f = mix(vec3(0.56, 0.62, 0.30), vec3(0.74, 0.68, 0.38), step(0.52, textureLod(grain, floor(vec2(x2 * 7.0 + a * 9.0, a * 46.0)) * 0.137, 0.0).r));
		vec3 m = mix(f, mix(vec3(0.27, 0.36, 0.19), vec3(0.42, 0.50, 0.25), textureLod(grain, vec2(x2 * 3.4, a * 9.0), 0.5).g), wood2) * mix(1.12, 0.84, k); c = mix(c, far_off(m, 420.0), smoothstep(h2 + w, h2 - w, a));
	}
	// ---- the ground: fields side by side, hedges of longer grass between, all of it real grass from above
	float flat_ = -(e.y + LOW) / 420.0;
	if (a < flat_ + w) {
		float far = (e.y + LOW) / max(-a, 0.0045); vec2 g = on ? vec2(far * side, b * far + go) : vec2(b * far, far * -ahead + gone * 1.0); float lod = log2(max(px * far * 256.0, 1.0));
		vec2 plot = floor(vec2((g.y + g.x * 0.22) / 74.0, (far + 14.0) / 58.0)); float r = hash1(plot + side * 3.0); if (far < 44.0) { r = 0.1; }
		vec3 f = r < 0.40 ? vec3(0.47, 0.57, 0.22) : r < 0.62 ? vec3(0.60, 0.63, 0.28) : r < 0.82 ? vec3(0.79, 0.68, 0.36) : vec3(0.38, 0.50, 0.21);
		if (r > 0.40) { float cut = fract(g.x * 0.36 + g.y * 0.05); f *= 1.0 + (smoothstep(0.25, 0.5, abs(cut - 0.5)) - 0.5) * 0.22 * clamp(2.0 - px * far * 1.6, 0.0, 1.0); }                                   // (furrows)
		float n = textureLod(grain, g * 0.021, 0.0).b, n2 = textureLod(grain, g.yx * 0.085, max(lod - 5.0, 0.0)).g; f *= 0.70 + n * 0.34 + n2 * 0.30; f = mix(f, f * vec3(1.16, 1.02, 0.70), smoothstep(0.45, 0.75, n) * 0.7);
		if (far < 90.0) {                                  // blades, smeared along the way we're going, as an eye sees them
			vec2 run = vec2(0.0, clamp(speed_ * 0.013, 0.0, 0.30)); vec2 gx = dFdx(g) * 0.5, gy = dFdy(g) * 0.5; if (length(run) * 0.5 > length(gx)) { gx = run * 0.5; }
			vec3 m = textureGrad(meadow, g * 0.5, gx, gy).rgb * 2.0; f *= mix(vec3(1.0), m, 0.95 * smoothstep(90.0, 30.0, far));
			if (fine > 0.5) { float dots = textureLod(grain, g * vec2(0.42, 0.20), 1.0).r * textureLod(grain, g * 0.03, 0.0).g; f = mix(f, vec3(0.98, 0.94, 0.86), smoothstep(0.36, 0.50, dots) * 0.42 * smoothstep(60.0, 12.0, far)); }
		}
		if (on && fine > 0.5) {                            // the shade under the trees, long: the sun's low
			for (int i = 0; i < 2; i++) { float D = i == 0 ? 36.0 : 85.0, every = i == 0 ? 43.0 : 19.0, gaps = i == 0 ? 0.52 : 0.30; float cell = floor(g.y / every), r4 = hash1(vec2(cell, side + (i == 0 ? 9.0 : 6.0))); if (r4 < thin(cell, every, gaps)) { continue; }
				float r5 = fract(r4 * 19.17), size = 12.0 * mix(0.72, 1.16, fract(r4 * 57.31)); vec2 q = vec2(g.x - side * D + 5.0, g.y - (cell + 0.5 + (r5 - 0.5) * max(0.0, 1.0 - size / every)) * every + 1.5) / vec2(7.5, 4.4); f *= mix(vec3(1.0), vec3(0.50, 0.58, 0.66), smoothstep(1.1, 0.45, length(q) + (n2 - 0.5) * 0.5)); }
		}
		f += f * vec3(0.55, 0.40, 0.05) * pow(sun, 3.0);
		if (!on) {                                         // the line itself: stones, sleepers, two rails
			float x = abs(b * far), bed_ = smoothstep(1.95, 1.60, x + (n2 - 0.5) * 0.5); vec3 st = vec3(0.50, 0.46, 0.42) * (0.62 + 0.76 * textureLod(grain, g * vec2(1.3, 0.5), max(lod - 3.0, 0.0)).g);
			float s = fract(g.y / 0.62); st = mix(st, vec3(0.34, 0.29, 0.26), smoothstep(1.28, 1.22, x) * mix(smoothstep(0.30, 0.24, abs(s - 0.5)), 0.40, clamp(max(px * far * far * 1.2, speed_ * 0.06), 0.0, 1.0)));
			f = mix(f, st, bed_); f = mix(f, mix(vec3(0.36, 0.29, 0.26), vec3(0.92, 0.88, 0.82), smoothstep(0.034, 0.020, abs(x - 0.72))), smoothstep(0.052 + px * far, 0.040, abs(x - 0.72)));
		}
		c = mix(c, far_off(f, far * 0.9), smoothstep(flat_ + w, flat_ - w, a));
	}
	// ---- what stands on it, far to near
	if (on) {
		vec4 t = row(a, b, go + side * 700.0, e.y, 190.0, 9.0, 2.0 + side, 0.16, px, -1); c = mix(c, far_off(t.rgb * vec3(0.94, 0.98, 1.0), 330.0), t.a);
		if (fine > 0.5) { t = row(a, b, go + side * 200.0, e.y, 130.0, 76.0, 4.0 + side, 0.62, px, 6); c = mix(c, far_off(t.rgb, 200.0), t.a); }
		t = row(a, b, go, e.y, 85.0, 19.0, 6.0 + side, 0.30, px, -1); c = mix(c, far_off(t.rgb, 100.0), t.a);
		if (fine > 0.5) { t = row(a * 2.4 + (e.y + LOW) / 60.0 * 1.4, b, go + 31.0, e.y, 60.0, 11.6, 8.0 + side, 0.46, px, 4); c = mix(c, far_off(t.rgb, 70.0), t.a); }                       // (a hedge)
		t = row(a, b, go, e.y, 36.0, 43.0, 9.0 + side, 0.52, px, -1); c = mix(c, t.rgb + t.rgb * vec3(0.5, 0.36, 0.05) * pow(sun, 3.0), t.a);
		float z = b * 9.0 + go, s = fract(z / 34.0) * 2.0 - 1.0, dip = (s * s - 1.0) * 0.075, line = 0.0;        // the wires, 9 m away, and what holds them up
		for (int i = 0; i < 3; i++) { line = max(line, smoothstep(w + 0.0024, 0.0005, abs(a - (0.50 + float(i) * 0.055 + dip)))); }
		float m = abs(1.0 - abs(s)) * 17.0 / 9.0, blur = 0.004 + speed_ * 0.0009, pole = smoothstep(w + 0.012 + blur, 0.008 - blur * 0.3, m) * step(a, 0.66); pole = max(pole, smoothstep(0.13, 0.11, m) * smoothstep(w + 0.010, 0.005, abs(a - 0.625)));
		c = mix(c, vec3(0.30, 0.26, 0.25) + 0.12 * smoothstep(-0.02, 0.02, (s > 0.0 ? 1.0 - s : -1.0 - s)), max(line * 0.70, pole * 0.88));
		if (flowers > 0.5) {
			for (int i = 0; i < 2; i++) {
				float D = i == 0 ? 8.5 : 4.6, every = i == 0 ? 3.3 : 4.1, y = e.y + LOW + a * D, x = b * D + go + float(i) * 1.3, cell = floor(x / every), r = hash1(vec2(cell, 31.0 + float(i) + side)), r2 = fract(r * 7.3), high = mix(2.9, 5.4, r), R = mix(0.62, 1.15, r2), soft = px * D * 1.5 + 0.02;
				x -= (cell + 0.5 + (r2 - 0.5) * 0.35) * every; if (r < 0.10) { continue; }
				float stem = smoothstep(0.055 + soft, 0.055, abs(x + sin(y * 0.9 + r * 6.0) * 0.10 - sin(high * 0.9 + r * 6.0) * 0.10)) * step(y, high); vec2 l = vec2(abs(x) - 0.42, y - high * 0.42 - abs(x) * 0.55); float leaf = smoothstep(1.0, 0.86, length(l / vec2(0.44, 0.13)));
				c = mix(c, mix(vec3(0.26, 0.40, 0.14), vec3(0.50, 0.66, 0.26), clamp(0.5 + x * 5.0 * side, 0.0, 1.0)), max(stem, leaf));
				vec2 q = vec2(x, (y - high) * 1.18); float d_ = length(q), an = atan(q.y, q.x) + r * 6.28, pet = R * (0.70 + 0.30 * sqrt(abs(cos(an * 6.0)))); vec3 pc = r2 < 0.45 ? vec3(0.99, 0.97, 0.95) : r2 < 0.75 ? vec3(0.98, 0.74, 0.80) : vec3(0.84, 0.76, 0.96);
				pc *= 0.80 + 0.20 * smoothstep(0.2, 0.9, d_ / R) + 0.06 * cos(an * 12.0); pc = mix(pc, vec3(0.95, 0.72, 0.22) * (0.86 + 0.28 * hash1(floor(q * 26.0))), smoothstep(R * 0.31 + soft, R * 0.29, d_)); c = mix(c, pc + vec3(0.12, 0.08, 0.02) * pow(sun, 2.0), smoothstep(pet + soft, pet, d_));
			}
		}
		if (fine > 0.5 || a < -0.5) { float tall = 0.30 + 0.34 * textureLod(grain, vec2((b * 4.6 + go) * 0.035, 0.4), 0.0).b + 0.10 * textureLod(grain, vec2((b * 4.6 + go) * 0.50, 0.1), 2.0).g, y = e.y + LOW + a * 4.6;                      // long grass right by the track, a blur
		if (y < tall) { vec3 q = mix(vec3(0.38, 0.45, 0.16), vec3(0.74, 0.70, 0.38), clamp(y / tall, 0.0, 1.0)) * (0.62 + 0.8 * textureLod(grain, vec2((b * 4.6 + go) * 0.33, y * 0.35), 1.5).g); c = mix(c, q, smoothstep(tall, tall * 0.45, y) * 0.80); } }
	} else {                                               // either side of the line, going away to a point
		for (int i = 0; i < 3; i++) { float D = 230.0 - float(i) * 70.0; vec4 t = row(a, b, 40.0 * float(i) + 6.0, e.y, D, 13.0, 20.0 + float(i) + ahead, 0.18, px, -1); c = mix(c, far_off(t.rgb, D * 1.4), t.a * smoothstep(6.0, 9.0, abs(b * D))); }
	}
	c = mix(c, sky_low, 0.07);
	if (night > 0.0) {                                     // (the same field; none of the light)
		float lum = dot(c, vec3(0.3, 0.6, 0.1)); c = mix(vec3(lum), c, 0.35) * vec3(0.030, 0.038, 0.050) + vec3(0.020, 0.027, 0.036) * exp(-max(a, 0.0) * 5.0) * smoothstep(-0.05, 0.02, a); float who = on ? standing(a, b, go + side * 90.0, e.y) : 0.0; c = mix(c, vec3(0.004), who * 0.92);
		vec3 lamp = torchlit(e + v * 9.0, -v) * 0.10; c += lamp * lum * (0.35 + 0.65 * who);
	}
	if (fine > 0.5 || night > 0.0) {                                      // the glass: the carriage in it, faintly, and where it's been wiped
		vec3 n = on ? vec3(sign(d.x), 0.0, 0.0) : vec3(0.0, 0.0, sign(d.z)); float nv = abs(dot(v, n)); vec3 g = e + v * ((on ? 1.42 - e.x * n.x : 7.97 - e.z * n.z) / nv);
		vec2 q = on ? g.zy : g.xy; float each = hash1(vec2(floor((q.x + 0.05) * 0.54), n.x + n.z * 3.0));           // (no two panes are set quite alike, or as clean)
		vec4 wipe = texture(grain, vec2(q.x * 0.9 + q.y * 0.35, q.y * 0.55 - q.x * 0.12) + each), spots = texture(grain, q * 3.1);
		vec3 lean = vec3(0.0, (each - 0.5) * 0.030, (fract(each * 7.3) - 0.5) * 0.030); lean += vec3(0.0, wipe.g - 0.5, wipe.b - 0.5) * 0.030;          // old glass isn't flat
		float f = 0.075 + 0.925 * pow(1.0 - nv, 5.0); vec3 r = seen_from(g, reflect(v, normalize(n + (on ? lean : lean.zyx))), 1.0); r *= r * (1.9 - 0.8 * r); if (torch_way.w > 0.0 || torch.w > 0.0) { r = r * (1.0 - torch_way.w) * 0.3 + r * TORCH * torch.w * 0.10 + TORCH * torch_glint(g, -n, 500.0, e) * 0.9; }
		c = c * (1.0 - min(f * 0.9, 0.8)) + r * min(f * 1.35, 0.95);
		float low_ = smoothstep(1.30, 0.98, q.y), smear = smoothstep(0.22, 0.62, wipe.b * spots.r), run = smoothstep(0.62, 0.80, textureLod(grain, vec2(q.x * 1.9, q.y * 0.07 + each), 0.0).g) * smoothstep(0.35, 0.6, wipe.r + 0.15);
		vec2 h = vec2(fract(q.x * 0.54 + each) - 0.5, q.y - 1.36 - each * 0.12) * vec2(1.85, 1.0); float hand = step(0.62, each) * smoothstep(0.085, 0.03, length(h * vec2(1.0, 0.8)) + (spots.g - 0.5) * 0.05);          // somebody leant on it
		float dirt = smear * (0.55 + each * 0.7) + low_ * (0.35 + spots.b * 0.5) + run * 0.35 + hand * 0.8; float hit = 0.035 + 0.16 * pow(sun, 3.0);
		c = mix(c, c * vec3(0.90, 0.88, 0.84), clamp(dirt * 0.5, 0.0, 0.6)) + (torch_way.w > 0.0 ? torchlit(g, -n) * dirt * 0.10 : vec3(1.0, 0.90, 0.74) * dirt * hit * passing_trees(way_in(g, sun_day).xy));
	}
	ALBEDO = to_out(min(in_air(with_beams(c, e, at), at - e, length(at - e)), vec3(1.0)));
}
