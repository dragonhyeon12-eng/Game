shader_type spatial;
// Everything the second half of the line is built from (scripts/blocks.gd). Vertex alpha: what it's made of; UV: metres; UV2: where its light is.
// The light was worked out beforehand (tools/bake/real.py): how much falls here, and how much more would if this bit leant a little one way
// or the other, so the relief is lit by the room it's really in. What has no such picture gets one light from one side, and the sky.
render_mode unshaded, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/stuff.gdshaderinc"
#include "res://shaders/around.gdshaderinc"
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/under.gdshaderinc"
uniform sampler2D light : filter_linear, repeat_disable;
uniform sampler2D lean : filter_linear, repeat_disable;
uniform sampler2D light2 : filter_linear, repeat_disable, hint_default_black;           // lamps that can be put on: one to a channel
uniform sampler2D light3 : filter_linear, repeat_disable, hint_default_black;
uniform vec4 on2 = vec4(0.0);                          // how much each is on
uniform vec4 on3 = vec4(0.0);
uniform vec3 on_c = vec3(1.0, 0.84, 0.60);
uniform vec3 dyes[6];                                  // or each its own
uniform float dyed = 0.0;
uniform vec4 lots[6];                                  // which lamps' own faces go dark with which of those: x, z to x, z
uniform float lots_on = 0.0;
uniform float grout = 0.0;                             // how black the lines between the tiles are, drawn so they stay sharp
uniform vec4 tide = vec4(0.0);                         // where the water's stood (three heights; w: 1 if it has): it leaves a line
uniform float wavers = 0.0;                            // what's under water sways, seen from above it
uniform sampler2D from_above : filter_linear, repeat_disable;   // out of doors: the light on the ground, from above
uniform vec4 shade_at = vec4(0.0);
uniform vec3 shade_out = vec3(1.0);                    // and where nobody's worked it out
uniform float many = 0.0;                              // there are a lot of this one (by_street)
uniform float lit = 0.0;                               // is there a picture of the light?
uniform float shine = 1.0;                             // how much shiny things show of what's round them (0: there's no picture of that)
uniform float bright = 1.0;
uniform vec3 shaft = vec3(0.0);                        // the sun, where it gets through a gap in the cloud (the same gaps as the beams)
uniform vec3 to_key = vec3(0.45, 0.80, 0.40);          // toward the light
uniform vec3 key = vec3(0.42, 0.40, 0.34);
uniform vec3 above = vec3(0.66, 0.69, 0.74);
uniform vec3 below = vec3(0.46, 0.44, 0.42);
uniform float outside = 0.0;                           // 1: clouds pass over
uniform float moss = 0.0;                              // how high it's climbed, in metres
uniform float moss_from = 0.0;                         // (counted from here)
uniform vec4 whole = vec4(0.0);                         // where none have, and nothing's got old: x, z to x, z
uniform float lost = 0.0;                              // how many of its tiles have come off
uniform float vary = 1.0;                              // tiles and slabs: how different one is from the next
uniform float damp = 0.0;                              // floors: how much of them is wet
uniform float trains = 0.0;                            // the third of its lamps is a train going by
uniform int lamps = 0;
uniform vec4 lamp_at[8];                               // where, and how far it reaches
uniform vec4 lamp_c[8];                                // what colour, and how bright now
varying vec3 at; varying vec3 n; varying vec4 tone; varying vec4 tint;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize(MODEL_NORMAL_MATRIX * NORMAL); tone = COLOR; tint = vec4(1.0); POSITION = over_water(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), at.y, CAMERA_POSITION_WORLD.y);
}

float line(float x, float every, float half_, float soft) { float d = abs(fract(x / every + 0.5) - 0.5) * every; return 1.0 - smoothstep(half_, half_ + soft, d); }

vec3 own_light(vec3 c, vec3 p, vec3 nn) {
	if (lots_on < 0.5) { return c; }
	float g = 1.0; float on[6] = float[6](on2.x, on2.y, on2.z, on3.x, on3.y, on3.z); bool in_ = false; for (int i = 0; i < 6; i++) { vec4 q = lots[i]; if (p.x > q.x && p.x < q.z && p.z > q.y && p.z < q.w) { g = on[i]; in_ = true; } } if (!in_ && streets > 0.5) { g = street(p, nn).y; }
	return c * (0.05 + 0.95 * g) + torchlit(p, nn) * c * 0.35 * (1.0 - g);
}


void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD; float dist = length(to); vec3 v = to / max(dist, 0.001); int k = int(tone.a * 32.0 + 0.5); vec3 nn = normalize(n);
	if (k == 9) { ALBEDO = to_out(min(mix(own_light(tone.rgb, at, nn), haze.rgb, (1.0 - exp(-dist * haze.a)) * 0.75), vec3(1.0))); }
	else {
		vec2 U = UV, tu = vec2(0.0);
		if (wavers > 0.0 && at.y < pool[0].x && CAMERA_POSITION_WORLD.y > pool[0].x) {          // (long bends, and short ones on them)
			vec2 p = at.xz + at.y * 0.4; float q = min(pool[0].x - at.y, 1.6) * wavers; tu = vec2(sin(p.y * 2.3 + TIME * 0.9 + 1.7 * sin(p.x * 1.1 + TIME * 0.31)) + 0.55 * sin(p.y * 5.9 - TIME * 1.3 + p.x * 1.9) + 0.30 * sin(p.x * 11.0 + p.y * 7.0 + TIME * 1.9), sin(p.x * 2.6 - TIME * 0.8 + 1.5 * sin(p.y * 0.9 - TIME * 0.27)) + 0.55 * sin(p.x * 6.7 + TIME * 1.1 - p.y * 2.3) + 0.30 * sin(p.y * 12.0 - p.x * 6.0 - TIME * 1.7)) * q; U += tu;
		}
		vec2 g = abs(nn.y) > 0.6 ? at.xz : abs(nn.x) > 0.6 ? at.zy : at.xy; vec4 far = texture(grain, g * 0.037 + 0.2), mid = texture(grain, g * 0.23);
		vec3 paint = to_light(tone.rgb); Made m; float metal = 0.0, soak = 1.0; bool out_ = k == 6 || k == 12;
		if (k == 12) {                                      // a whole town of the same street, from afar: lawns, roads and lanes, 20 m by 26
			vec2 p = at.xz; float z = abs(fract(p.y / 26.0 + 0.5) - 0.5) * 26.0, x = abs(fract(p.x / 20.0 + 0.5) - 0.5) * 20.0, px = max(fwidth(p.x), fwidth(p.y));
			m = loose(6, p, far.b); Made tar = loose(7, p, far.r), flag = layer(14, p); vec4 worn = texture(grain, p * 0.011 + 0.4); vec3 walk = to_light(vec3(0.84, 0.81, 0.76)) * (0.88 + far.g * 0.20), road = to_light(vec3(0.47, 0.47, 0.49)) * (0.80 + far.r * 0.26 + worn.g * 0.16);
			float lane = 1.0 - smoothstep(1.35, 1.35 + px + 0.03, x), walks = 1.0 - smoothstep(5.2, 5.2 + px + 0.03, z), way = 1.0 - smoothstep(3.5, 3.5 + px, z), paved = max(walks, lane); vec3 lawn = paint * m.c * (0.80 + far.g * 0.40) * mix(vec3(1.0), vec3(1.12, 1.02, 0.70), smoothstep(0.45, 0.75, worn.r) * 0.6);
			float joint = max(line(walks > 0.5 ? p.x : p.y, 1.55, 0.006, px + 0.006), walks > 0.5 ? line(z - 4.35, 40.0, 0.006, px + 0.006) : 0.0) * (1.0 - way) * paved; walk *= 1.0 - 0.45 * joint * clamp(0.02 / px, 0.0, 1.0);
			// the road's been driven on, dug up, and mended
			float wheels = line(z - 1.75, 1.5, 0.22, 0.45); road *= 1.0 - 0.10 * wheels - 0.10 * smoothstep(0.55, 0.8, worn.b) * line(z - 1.75, 100.0, 0.25, 0.6); vec2 cell = floor(vec2(p.x / 9.0, p.y / 26.0 + 0.5)); float mend = step(0.72, hash1(cell)) * step(abs(p.x - (cell.x + 0.3 + 0.4 * hash1(cell + 3.0)) * 9.0), 0.9 + hash1(cell + 5.0)) * step(abs(fract(p.y / 26.0 + 0.5) * 26.0 - 13.0 - 3.6 * (hash1(cell + 9.0) - 0.5)), 0.8); road *= 1.0 - 0.22 * mend;
			paint = mix(lawn, walk, paved); paint = mix(paint, to_light(vec3(0.72, 0.70, 0.67)), 1.0 - smoothstep(3.66, 3.66 + px, z)); paint = mix(paint, road, way); paint = mix(paint, to_light(vec3(0.90, 0.89, 0.84)) * (0.75 + 0.35 * mid.g), line(p.y, 26.0, 0.06, px) * step(0.5, fract(p.x / 5.0)) * (0.62 + 0.30 * step(0.35, mid.r)));
			soak = max(way, paved * 0.7); paint *= mix(mix(vec3(1.0), flag.c, paved), tar.c, way); m.slope = mix(mix(m.slope, flag.slope, paved), tar.slope, way); m.open = mix(mix(m.open, flag.open, paved), tar.open, way); m.c = vec3(1.0); m.rough = mix(1.0, 0.86, way);
		} else if (k == 6 || k == 15 || k == 16 || k == 17 || k == 7) { m = loose(k, k == 6 ? at.xz : UV, mid.b * 0.6 + far.r * 0.4); }
		else if (k == 10) { m = Made(vec3(1.0), vec2(0.0), 0.04, 1.0, 1.0); }
		else { m = layer(k, U); }
		if (tide.w > 0.0 && at.y < tide.x + 0.5 && k != 9) { vec3 e = abs(vec3(at.y) - tide.xyz - (texture(grain, vec2(at.x + at.z, at.y * 0.2) * 0.11).g - 0.5) * vec3(0.10)); float t = min(e.x, min(e.y, e.z)); float g = texture(grain, vec2(at.x + at.z, at.y) * 0.4).b; m.c *= 1.0 - 0.42 * smoothstep(0.07, 0.0, t) * (0.5 + 0.7 * g); m.c *= mix(vec3(1.0), vec3(0.80, 0.90, 0.80) * (0.80 + 0.35 * g), smoothstep(tide.x + 0.02, tide.x - 0.4, at.y) * 0.8); }
		if (grout > 0.0 && k == 1) { vec2 w = max(fwidth(U), vec2(1e-5)), d = abs(fract(U / 0.2 + 0.5) - 0.5) * 0.2, h = max(vec2(0.0042), w * 0.75), l = (1.0 - smoothstep(h - w * 0.5, h + w * 0.8, d)) * 0.0042 / h; l = mix(l, vec2(0.042), clamp(w * 12.0 - 0.6, 0.0, 1.0)); m.c *= 1.0 - grout * max(l.x, l.y); }
		if (vary < 1.0 && (k == 1 || k == 2)) { m.c = mix(vec3(1.0), m.c, vary); }
		if (k == 6) { paint *= 0.72 + far.g * 0.34 + far.b * 0.26; paint = mix(paint, paint * vec3(1.18, 1.04, 0.62), smoothstep(0.45, 0.8, far.r) * 0.45); }          // (drier here, greener there)
		if (k == 11) { float hue = max(tone.r, max(tone.g, tone.b)) - min(tone.r, min(tone.g, tone.b)); metal = (1.0 - smoothstep(0.06, 0.22, hue)) * m.paint * (1.0 - smoothstep(0.82, 0.90, max(tone.r, max(tone.g, tone.b)))); }          // bare steel; painted, if it has a colour
		vec3 base = paint * to_light(m.c * 0.5) / 0.2176;                                   // (0.5 to the 2.2)
		// years: what's settled, what's run down it, where it's cracked, which tiles have gone
		bool kept = at.x > whole.x && at.x < whole.z && at.z > whole.y && at.z < whole.w; float age_ = kept ? age * 0.35 : age, lost_ = kept ? 0.0 : lost;
		if (!out_ && age_ > 0.0) {
			float grime = smoothstep(0.40, 0.75, far.b * 0.6 + mid.g * 0.4) * age_; base *= 1.0 - grime * 0.20 * (0.6 + (1.0 - m.open) * 1.6);
			if (abs(nn.y) < 0.5) {
				float run = texture(grain, vec2(g.x * 0.62, at.y * 0.030)).g * 0.62 + texture(grain, vec2(g.x * 2.7, at.y * 0.11 + 0.3)).r * 0.38; run = smoothstep(0.52, 0.80, run) * age_ * (0.35 + 0.65 * smoothstep(0.4, 4.0, at.y));
				base *= mix(vec3(1.0), vec3(0.72, 0.62, 0.48), run * 0.62); m.rough = mix(m.rough, 0.8, run * 0.5); if (k != 11) { base *= 1.0 - 0.22 * age_ * smoothstep(0.55, 0.0, at.y) * step(-0.02, at.y) * (0.5 + mid.r); }
			}
			if (fine > 0.5 && (k == 0 || k == 2 || k == 14 || k == 19)) { Made o = layer(22, g * 1.25); float some = smoothstep(0.50, 0.32, far.g + 0.24 - age_ * 0.32) * smoothstep(0.08, 0.3, age_); base *= mix(vec3(1.0), to_light(o.c * 0.5) / 0.2176, some); m.slope += o.slope * some; m.open *= mix(1.0, o.open, some); }
			if (k == 1 && lost_ > 0.0) {
				vec2 id = floor(UV / 0.2), f = fract(UV / 0.2); vec4 q = texture(grain, (id + 0.5) * 0.2 * 0.061 + 0.13); float few = q.r * 0.34 + q.b * 0.30 + texture(grain, (id + 0.5) * 0.2 * 0.031 + 0.37).b * 0.36 + (hash1(id) - 0.5) * 0.13;          // (in patches, as they'd come away)
				if (few > 0.71 - lost_ * 0.76) {
					Made o = layer(14, UV * 1.7); float shade = smoothstep(0.0, 0.10, 1.0 - f.y) * smoothstep(0.0, 0.05, f.x) * smoothstep(0.0, 0.05, 1.0 - f.x) * 0.7 + 0.3; float lines = 0.86 + 0.14 * sin((f.y * 6.0 + hash1(id + 3.7)) * 6.28);
					base = to_light(vec3(0.70, 0.66, 0.60)) * to_light(o.c * 0.5) / 0.2176 * shade * lines; m = o; m.rough = 0.95; m.open *= shade;
				}
			}
		}
		if (moss > 0.0) {
			float h = max(at.y - moss_from, 0.0) / moss; float a = far.b * 0.55 + far.g * 0.35 + mid.b * 0.30 + (1.0 - m.open) * 0.35 + (nn.y > 0.6 ? (at.y < 0.2 ? -0.16 : 0.10) : 0.0); a = smoothstep(0.0, 0.17, a - 0.50 - h * h * 0.75 - h * 0.18);
			if (a > 0.01) {
				Made q = loose(16, g, mid.r); a = clamp(a * 1.7 - (1.0 - q.open) * 0.45 * (1.0 - a), 0.0, 1.0); vec3 green = to_light(mix(vec3(0.34, 0.44, 0.15), vec3(0.62, 0.68, 0.27), mid.g * 0.7 + far.r * 0.4)); m = blend(m, q, a); base = mix(base, green * to_light(q.c * 0.5) / 0.2176, a); metal *= 1.0 - a;
			}
		}
		// the light
		vec3 fall; vec2 side = vec2(0.0); float edge = clamp(2.4 - dist * 0.10, 0.25, 1.0);           // (relief fades with distance: it's finer than the screen)
		if (lit > 0.5 && UV2.x > 0.0) { fall = texture(light, UV2).rgb; fall = fall * fall * 4.0; side = (texture(lean, UV2).rg - 0.5) * 2.4; }
		else if (out_ && shade_at.z > 0.0) {
			vec2 q = (at.xz - shade_at.xy) * shade_at.zw, e = smoothstep(vec2(0.0), vec2(0.03), min(q, 1.0 - q)); fall = texture(from_above, clamp(q, 0.0, 1.0)).rgb; fall = mix(shade_out, fall * fall * 4.0, e.x * e.y); side = normalize(to_key).xz * vec2(0.9, -0.9) * clamp(fall.r, 0.0, 1.0);
		} else {
			float d = max(dot(nn, normalize(to_key)), 0.0); fall = to_light(mix(below, above, nn.y * 0.5 + 0.5) + key * d) * 1.12; side = vec2(0.25, 0.35);
			for (int i = 0; i < lamps; i++) { vec3 o = lamp_at[i].xyz - at; float r = length(o), a = clamp(1.0 - r / lamp_at[i].w, 0.0, 1.0); fall += lamp_c[i].rgb * lamp_c[i].a * a * a * (0.45 + 0.55 * max(dot(nn, o / max(r, 0.01)), 0.0)); }
		}
		fall = by_street(fall, at, nn, many); fall += ember_lit(at, nn) / max(bright, 0.2);
		if (lit < 0.5 && dyed > 0.5 && on3.z > 0.0) { fall += dyes[5] * on3.z * 0.35 + dyes[5] * on3.z * max(dot(nn, vec3(0.392, 0.588, 0.707)), 0.0) * 0.8; }          // (the moon, on what wasn't worked out)
		if (lit > 0.5 && (on2 != vec4(0.0) || on3 != vec4(0.0))) { vec4 a = texture(light2, UV2), b = texture(light3, UV2); if (trains > 0.5) { a.b *= sqrt(by_train(at)); } fall += on_c * (1.0 - dyed) * (dot(a * a, on2) + dot(b * b, on3)) * 4.0; if (dyed > 0.5) { a *= a * on2 * 4.0; b *= b * on3 * 4.0; fall += dyes[0] * a.r + dyes[1] * a.g + dyes[2] * a.b + dyes[3] * b.r + dyes[4] * b.g + dyes[5] * b.b; } }
		if (shaft.r > 0.0 && !out_) { fall += shaft * through(at) * max(dot(nn, the_sun()), 0.0); }
		fall *= bright; if (outside > 0.5) { vec3 c = clouded(at.xz); fall *= c * c; }
		if (!out_ && lit > 0.5) { float living = smoothstep(0.35, 0.75, 1.0 - base.b / max(base.g, 0.001)) * step(base.r, base.g * 1.12); fall /= 1.0 + max(dot(fall, vec3(0.33)) - 1.2, 0.0) * 0.30 * living; base = mix(base, vec3(dot(base, vec3(0.30, 0.59, 0.11))) * vec3(1.04, 1.0, 0.70), 0.16 * living * smoothstep(0.8, 2.0, fall.g)); }          // (moss in the sun)
		vec3 lamp = vec3(0.0); vec3 nt = nn;
		if (torch.w > 0.0) {                                // the lamp in your hand: it comes from beside your eye, so it finds every joint and chip
			vec3 px = dFdx(at), py = dFdy(at); vec2 ux = dFdx(UV), uy = dFdy(UV); vec3 T = px * uy.y - py * ux.y, B = py * ux.x - px * uy.x; float s = max(dot(T, T), dot(B, B)); if (s > 0.0) { s = 1.0 / sqrt(s); nt = normalize(nn + (T * m.slope.x + B * m.slope.y) * s * sign(ux.x * uy.y - uy.x * ux.y) * edge * 0.9); }
			if (k == 1) { vec2 id = floor(U / 0.2); nt = normalize(nt + (vec3(hash1(id), hash1(id + 7.1), hash1(id + 3.3)) - 0.5) * 0.07); }          // (no two tiles lie quite alike)
			lamp = torchlit(at, nt) * mix(1.0, m.open, 0.8);
		}
		vec2 slope = m.slope * edge; vec3 now = fall * max(1.0 + dot(slope, side), 0.15) * mix(1.0, m.open, edge * 0.9) + lamp;
		// wet floor: darker, and a mirror where it's pooled
		float rough = clamp(m.rough + (mid.r - 0.5) * 0.12, 0.05, 1.0); float wet = 0.0, dry = rough;
		if (damp > 0.0 && nn.y > 0.7 && k != 6) { float w = far.r * 0.55 + far.b * 0.35 + mid.b * 0.16 + (1.0 - m.open) * 0.2 + damp * 0.34 - 0.10; wet = smoothstep(0.60, 0.74, w) * soak; float moist = smoothstep(0.40, 0.68, w) * soak; base *= 1.0 - 0.34 * moist; rough = mix(rough, 0.45, moist * 0.6); dry = rough; rough = mix(rough, 0.04, wet); slope = mix(slope * (1.0 - 0.5 * moist), wake(at.xz) * 2.5, wet); }
		vec3 c = base * now * (1.0 - 0.80 * metal);
		// what's shiny shows the room
		if (shine > 0.0 && rough < 0.86) {
			vec3 px = dFdx(at), py = dFdy(at); vec2 ux = dFdx(UV), uy = dFdy(UV); vec3 T = px * uy.y - py * ux.y, B = py * ux.x - px * uy.x; float s = max(dot(T, T), dot(B, B)); vec3 nb = nn;
			if (s > 0.0 && fine > 0.5) { s = 1.0 / sqrt(s); float flip = sign(ux.x * uy.y - uy.x * ux.y); nb = normalize(nn + (T * slope.x + B * slope.y) * s * flip * 0.55); }
			float nv = clamp(dot(-v, nb), 0.02, 1.0); vec3 f0 = mix(vec3(0.045), clamp(paint * m.c, 0.0, 1.0), metal); float gloss = 1.0 - rough; vec3 f = f0 + (max(vec3(gloss), f0) - f0) * pow(1.0 - nv, 5.0);
			vec3 r = reflect(v, nb); vec3 turns = fwidth(r); float thin = log2(max((turns.x + turns.y + turns.z) * 90.0, 1.0)); vec3 seen = seen_from(at, r, max(rough * 7.0, thin)); float b = max(seen.r, max(seen.g, seen.b)); seen = to_light(seen) * (1.0 + 5.0 * smoothstep(0.86, 1.0, b) * gloss);          // (lamps are far brighter than a picture can say)
			vec3 past = max(max(room_min - at, at - room_max), vec3(0.0)); seen = mix(seen, min(to_light(haze.rgb), fall * 0.8), smoothstep(0.05, 0.6, max(past.x, max(past.y, past.z))) * (1.0 - 0.55 * metal));          // outside the room the picture was taken in, it isn't what's there
			float l = dot(fall, vec3(0.3, 0.59, 0.11)); c += seen * f * smoothstep(0.0, 0.30, l + 0.02) * mix(1.0, m.open, 0.7) * smoothstep(0.86, 0.55, rough) * shine;
		}
		// Lamps in it: the damp floor's wide shine and the pool's narrow one, each by how much of it there is. (One shine, narrowing from the edge of a pool inwards, drew a bright ring round every pool.)
		vec2 e = min(2.0 / max(vec2(pow(dry, 4.0), 0.0), vec2(0.002)), vec2(420.0)); vec2 part = vec2(1.0 - wet, wet);
		if (torch.w > 0.0 && dry < 0.9) {
			if (part.x > 0.02) { c += TORCH * torch_glint(at, nt, min(2.0 / max(pow(dry, 4.0), 0.0006), 900.0), CAMERA_POSITION_WORLD) * (1.0 - dry) * mix(0.16, 0.9, metal) * m.open * part.x; }
			if (part.y > 0.02) { c += TORCH * torch_glint(at, nt, 900.0, CAMERA_POSITION_WORLD) * 0.50 * m.open * part.y; }
		}
		if (streets > 0.5) {
			if (dry < 0.6 && part.x > 0.02) { c += SODIUM * street_glint(at, nn, e.x, CAMERA_POSITION_WORLD) * (1.0 - dry) * 0.10 * part.x; }
			if (part.y > 0.02) { c += SODIUM * street_glint(at, normalize(nn + (texture(grain, at.xz * 0.9).rgb - 0.5) * 0.10), e.y, CAMERA_POSITION_WORLD) * 0.50 * part.y; }
		}
		if (embers > 0.5) {
			if (dry < 0.6 && part.x > 0.02) { c += ember_glint(at, nn, e.x, CAMERA_POSITION_WORLD) * (1.0 - dry) * 0.05 * part.x; }
			if (part.y > 0.02) { c += ember_glint(at, normalize(nn + vec3(slope.x, 0.0, slope.y) * 0.3), e.y, CAMERA_POSITION_WORLD) * 0.28 * part.y; }
		}
		c = to_screen(c); c = watery(c, at, nn, v, dist, CAMERA_POSITION_WORLD);
		ALBEDO = to_out(min(with_beams(airy_to(c, to, dist), CAMERA_POSITION_WORLD, at), vec3(1.0)));
	}
}
