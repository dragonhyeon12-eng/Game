shader_type spatial;
// Everything built. Its colour and all the light that ever bounced on to it are in one picture (or two: day, evening). Here is added what
// changes with where you stand: the sheen, what the shiny things reflect, the relief up close, shade that moves, and the air in between.
render_mode unshaded, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/around.gdshaderinc"
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/water.gdshaderinc"

uniform sampler2D day : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D evening : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float two = 0.0;                                                          // is there an evening picture?
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;                    // fine, tiling: plaster, stone, cloth up close
uniform float grain_amount = 0.035;
uniform float grain_scale = 1.4;
uniform sampler2D surf : filter_linear_mipmap, repeat_disable;                    // red: how rough; green: how metal; blue: how much sun is on it
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;                   // red, green: slopes; blue: smears in the shine
uniform float sunlit = 1.0;                                                       // how much brighter it is in the sun than out of it, over what the picture says
uniform float holes_there = 0.0;                                                  // is there a wall with windows (air.gdshaderinc)?
uniform float shiny = 0.0;                                                        // 0: there's no `surf`
uniform vec4 wet = vec4(0.0);                                                     // the pool's edge: half its width, from, to; how wet
uniform vec4 tiles = vec4(0.0);                                                   // tiles: how wide, how high, half the line between them, how dark that is
uniform vec2 tiled = vec2(-100.0, 100.0);                                         // from what height, to what height
uniform vec4 vault = vec4(0.0);                                                   // a round ceiling: where it starts, how round (0: there isn't one)
uniform vec4 under = vec4(-100.0, 0.0, 1.0, 1.0);                                 // the water over some of it: its height, how much it bends things, tiles down there: how much bigger, how much darker
uniform vec4 water = vec4(0.0);                                                   // a pool in the sun: half its width, from, to, how high (0: none)
uniform float murk = 0.0;                                                          // how much a metre of it takes out of the light
uniform float brushed = 0.0;                                                      // metal here was brushed along its length: what it shows is drawn out up and down
varying vec3 at;
varying vec3 facing;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; facing = normalize(MODEL_NORMAL_MATRIX * NORMAL); }

// The lines between tiles, drawn rather than baked: sharp up close, and fading evenly to nothing far off instead of crawling.
// Under water you see them where the light says they are, not where they are. Returns: how much line there is; the tile's own number.
vec2 lines(vec3 to, vec3 f, vec3 eye) {
	vec2 q = f.y > 0.7 ? at.xz : (f.x > f.z ? at.zy : at.xy); vec2 size = tiles.xy; float dark = tiles.w;
	if (vault.y > 0.0 && at.y > vault.x && f.z < 0.7) { q = vec2(at.z, vault.x + vault.y * atan(at.y - vault.x, max(vault.y * 0.0001, abs(at.x)))); }
	vec2 w = max(fwidth(q), vec2(1e-5));
	if (at.y < under.x) {
		size *= under.z; dark *= under.w; vec2 p = eye.xz + to.xz * clamp((under.x - eye.y) / min(to.y, -0.001), 0.0, 1.0);
		vec2 a = textureLod(ripples, p * 0.17 + vec2(TIME * 0.007, TIME * 0.005), 2.0).rg - 0.5, b = textureLod(ripples, p.yx * 0.10 - vec2(TIME * 0.004, TIME * 0.006), 2.0).rg - 0.5;
		q += (a + b.yx) * min(under.x - at.y, 1.2) * under.y;
	}
	vec2 t = q / size; vec2 d = abs(fract(t - 0.5) - 0.5) * size; vec2 h = max(vec2(tiles.z), w * 0.7);
	vec2 l = (1.0 - smoothstep(h - w * 0.5, h + w * 0.8, d)) * tiles.z / h; l = mix(l, 2.0 * tiles.z / size, clamp(w * 2.4 / size - 0.6, 0.0, 1.0));
	return vec2(max(l.x, l.y) * dark, mix(hash1(floor(t)), 0.5, clamp(max(w.x / size.x, w.y / size.y) * 3.0, 0.0, 1.0)));
}

void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD; float dist = length(to); vec3 v = to / max(dist, 0.001); vec3 f = abs(facing);
	vec3 c = texture(day, UV).rgb;
	if (two > 0.0) { c = mix(c, texture(evening, UV).rgb, dusk); }
	c = pow(max(mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, rich), vec3(0.0)), vec3(lift));
	float lamp = smoothstep(0.66, 0.86, min(c.r, min(c.g, c.b)));                        // a lamp, or as bright as one
	vec2 q = f.y > 0.7 ? at.xz : (f.x > f.z ? at.zy : at.xy);
	float near = clamp(3.0 / dist, 0.0, 1.0);
	c *= 1.0 + (texture(grain, q * grain_scale).r - 0.5) * grain_amount * near * 2.0 * (1.0 - lamp * 0.8);
	c *= clouded(at.xz);
	if (murk > 0.0 && at.y < under.x) {                                                   // through water: red goes first, then green. Down with the light, and up again to you
		float down = under.x - at.y; float eye = CAMERA_POSITION_WORLD.y - under.x; float slant = abs(v.y);
		float path = eye > 0.0 ? down / sqrt(1.0 - (1.0 - slant * slant) * 0.565) : dist;
		c *= exp(-vec3(0.36, 0.075, 0.055) * murk * (path + down * 0.6));
	}
	vec2 tile = vec2(0.0, 0.5);
	if (tiles.x > 0.0 && at.y > tiled.x && at.y < tiled.y) { tile = lines(to, f, CAMERA_POSITION_WORLD); c *= (1.0 - tile.x) * (1.0 + (tile.y - 0.5) * 0.05); }
	if (shiny > 0.0) {
		vec3 m = texture(surf, UV).rgb; vec3 s = the_sun(); vec3 n = normalize(facing);
		if (trees > 0.0) { c *= mix(vec3(1.0), vec3(0.56, 0.62, 0.74), m.b * (1.0 - passing_trees(way_in(at, s).xy))); }          // a tree goes by, and the sun on the seats goes with it
		float lit = m.b;                                  // how much sun is on this bit of it. In the evening the sun's come round, so ask the window again
		if (dusk > 0.001) { lit = mix(m.b, holes_there > 0.5 ? in_sun_soft(at, s, 0.0) * step(0.02, dot(n, s)) : m.b * 0.6, dusk) * mix(1.0, beam_late, dusk); }
		c *= mix(vec3(1.0), mix(vec3(0.80, 0.81, 0.86), vec3(1.13, 1.07, 0.97), smoothstep(0.0, 0.75, lit)), sunlit * (1.0 - dusk * 0.45) * (1.0 - lamp * (1.0 - lit)));
		if (fine > 0.5) {
			vec3 u = texture(relief, q * 1.15).rgb; vec2 b = (u.xy - 0.5) * near * mix(0.12, 0.40, m.r) * (1.0 - 0.92 * m.g);
			float close = clamp(1.6 - dist * 0.45, 0.0, 1.0) * (1.0 - m.g);
			if (close > 0.0) {                                 // an arm's length away: the pores and brush marks, five times finer, and never lined up with the rest
				vec3 w = textureLod(relief, vec2(q.x * 0.8 - q.y * 0.6, q.x * 0.6 + q.y * 0.8) * 5.3, log2(max(dist * 4.5, 1.0)) + 0.4).rgb;
				b += (w.xy - 0.5) * close * mix(0.04, 0.16, m.r);
			}
			b += (texture(relief, q.yx * 0.21 + 0.37).xy - 0.5) * mix(0.03, 0.06, m.r) * (1.0 - m.g);           // and across the room: nothing's perfectly flat
			vec3 bump = f.y > 0.7 ? vec3(b.x, 0.0, b.y) : (f.x > f.z ? vec3(0.0, b.y, b.x) : vec3(b.x, b.y, 0.0));
			c *= 1.0 + dot(bump, s) * mix(0.35, 1.5, lit);                                    // the relief, by the sun's own direction where the sun is
			float rough = clamp(m.r + (u.z - 0.5) * 0.30 * (1.0 - m.g * (0.5 + 0.5 * brushed)), 0.04, 1.0); float f0 = 0.04;
			if (water.x > 0.0 && dusk < 0.99) {
				float day_ = 1.0 - dusk;
				if (at.y < water.w) { if (lit > 0.03) c *= mix(1.0, gathered(at.xz + s.xz / s.y * (water.w - at.y) * 0.6, water.w - at.y), clamp(lit * 1.3, 0.0, 1.0) * day_ * 0.75); }          // the net of light on the bottom
				else {                                          // and what bounces off the top, on to the walls and the ceiling: found by following it back to the water
					vec3 up = vec3(-s.x, s.y, -s.z); float far = (at.y - water.w) / up.y; vec2 w = at.xz - up.xz * far; float face = max(dot(-up, facing), 0.0);
					if (face > 0.02 && far < 8.0 && abs(w.x) < water.x && w.y < water.y && w.y > water.z) {
						float g = in_sun_soft(vec3(w.x, water.w, w.y), s, 0.6); float edge = smoothstep(0.0, 0.25, min(water.x - abs(w.x), min(water.y - w.y, w.y - water.z)));
						if (g > 0.01) { float k = gathered(w, min(far, 3.2)); c += c * beam.rgb * g * edge * face * smoothstep(0.55, 2.2, k) * 0.34 * exp(-far * 0.12) * day_; }
					}
				}
			}
			if (wet.w > 0.0 && facing.y > 0.7) {                                                   // splashed stone: darker, and a mirror where it's pooled
				float edge = max(abs(at.x) - wet.x, max(at.z - wet.y, wet.z - at.z));
				float w = smoothstep(0.35, 0.80, texture(grain, at.xz * 0.21).b * 0.75 + texture(grain, at.xz * 0.9).g * 0.25 + 0.42 - edge * 0.62) * wet.w * step(-0.02, edge);
				c *= mix(vec3(1.0), vec3(0.74, 0.70, 0.70), w); rough = mix(rough, 0.07, w); n = normalize(n + bump * (1.0 - w));
			} else { n = normalize(n + bump * (0.35 + rough) * (1.0 - brushed * smoothstep(0.25, 0.55, m.g))); }
			if (tiles.x > 0.0) { rough = mix(rough, 0.9, min(tile.x * 2.0, 1.0)); n = normalize(n + (vec3(tile.y, fract(tile.y * 7.3), fract(tile.y * 13.7)) - 0.5) * 0.035); }          // (no two tiles lie quite alike)
			float nv = clamp(dot(-v, n), 0.02, 1.0); vec3 tone = c / max(max(c.r, max(c.g, c.b)), 0.05);
			float fr = f0 + (1.0 - f0) * pow(1.0 - nv, 5.0); float keep = (1.0 - rough) * (1.0 - rough * 0.35);
			vec3 r = reflect(v, n);
			if (rough < 0.92) {
				vec3 turns = fwidth(r); float thin = log2(max((turns.x + turns.y + turns.z) * 130.0, 1.0));     // on a thin tube the whole room's in a few dots
				bool sheet = brushed > 0.5 && m.g > 0.3 && f.y < 0.7; vec3 seen = vec3(0.0); if (!sheet) { seen = seen_from(at, r, max(rough * 6.5, thin)); }
				if (sheet) {   // sheet steel and enamelled doors: a soft, long, smeared picture of the carriage, and what goes by outside going by in it
					float fur = (textureLod(grain, vec2(q.x * 0.30, q.y * 34.0), log2(max(dist * 7.0, 1.0)) + 0.6).g - 0.5) * smoothstep(0.75, 0.9, m.g) * smoothstep(0.36, 0.395, m.r);
					seen = seen_from(at, r - vec3(0.0, 0.07 - fur * 0.2, 0.0), max(rough * 5.8, thin)) * 0.56 + seen_from(at, r + vec3(0.0, 0.10 + fur * 0.2, 0.0), rough * 7.2) * 0.44; seen = seen * seen * (1.95 - 0.75 * seen);          // (a photograph of a room is flatter than the room)
					vec3 side = vec3(max(abs(r.x), 0.12), r.y, r.z); float go_by = passing_trees(way_in(at, side).xy); seen *= mix(1.0, go_by, 0.55) * (1.0 + fur * 0.16); seen *= 1.0 + 0.10 * smoothstep(0.35, 0.75, u.z);
				}
				float k = mix(clamp(fr * (0.25 + 2.6 * keep), 0.0, 1.0) * keep * 1.25, 0.72, mix(m.g, sqrt(m.g), brushed)) * shiny;
				k *= 1.0 - (1.0 - m.g) * lamp;             // (a lamp shows nothing but itself)
				c = mix(c, seen * mix(vec3(1.0), tone * 1.15, m.g), clamp(k, 0.0, 0.92));
			}
			float a2 = max(rough * rough, 0.006); float e = 2.0 / (a2 * a2 + 0.0008); float h = max(dot(n, normalize(s - v)), 0.0);     // the sun itself, in the shine
			c += beam.rgb * (pow(h, min(e, 1800.0)) * min(e * 0.05, 7.0) * mix(0.10, 0.5, m.g) * lit * (1.0 - dusk * 0.3) * keep * shiny);
		} else if (brushed > 0.5 && m.g > 0.3) {               // LOW: the metal still shows the carriage, from one look at the picture
			vec3 r = reflect(v, n); vec3 seen = seen_from(at, r, f.y < 0.7 ? 2.6 : 3.4); seen *= seen * (1.95 - 0.75 * seen); float go_by = passing_trees(way_in(at, vec3(max(abs(r.x), 0.12), r.yz)).xy);
			c = mix(c, seen * mix(1.0, go_by, 0.55) * mix(vec3(1.0), c / max(max(c.r, max(c.g, c.b)), 0.05) * 1.15, m.g), 0.72 * sqrt(m.g) * shiny);
		}
	}
	c = with_beams(airy_to(c, to, dist), CAMERA_POSITION_WORLD, at);
	ALBEDO = to_out(min(c, vec3(1.0)));
}
