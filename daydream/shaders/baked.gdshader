shader_type spatial;
// Everything built. Its colour and all the light that ever bounced on to it are in one picture (or two: day, evening). Here is added what
// changes with where you stand: the sheen, what the shiny things reflect, the relief up close, shade that moves, and the air in between.
render_mode unshaded, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/around.gdshaderinc"
#include "res://shaders/air.gdshaderinc"

uniform sampler2D day : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D evening : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float two = 0.0;                                                          // is there an evening picture?
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;                    // fine, tiling: plaster, stone, cloth up close
uniform float grain_amount = 0.10;
uniform float grain_scale = 1.4;
uniform sampler2D surf : filter_linear_mipmap, repeat_disable;                    // red: how rough; green: how metal; blue: how much sun is on it
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;                   // red, green: slopes; blue: smears in the shine
uniform float sunlit = 1.0;                                                       // how much brighter it is in the sun than out of it, over what the picture says
uniform float holes_there = 0.0;                                                  // is there a wall with windows (air.gdshaderinc)?
uniform float shiny = 0.0;                                                        // 0: there's no `surf`
uniform vec4 wet = vec4(0.0);                                                     // the pool's edge: half its width, from, to; how wet
varying vec3 at;
varying vec3 facing;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; facing = normalize(MODEL_NORMAL_MATRIX * NORMAL); }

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
	if (shiny > 0.0) {
		vec3 m = texture(surf, UV).rgb; vec3 s = the_sun(); vec3 n = normalize(facing);
		if (trees > 0.0) { c *= mix(vec3(1.0), vec3(0.56, 0.62, 0.74), m.b * (1.0 - passing_trees(way_in(at, s).xy))); }          // a tree goes by, and the sun on the seats goes with it
		float lit = m.b;                                  // how much sun is on this bit of it. In the evening the sun's come round, so ask the window again
		if (dusk > 0.001) { lit = mix(m.b, holes_there > 0.5 ? in_sun_soft(at, s, 0.0) * step(0.02, dot(n, s)) : m.b * 0.6, dusk) * mix(1.0, beam_late, dusk); }
		c *= mix(vec3(1.0), mix(vec3(0.80, 0.81, 0.86), vec3(1.13, 1.07, 0.97), smoothstep(0.0, 0.75, lit)), sunlit * (1.0 - dusk * 0.45) * (1.0 - lamp * (1.0 - lit)));
		if (fine > 0.5) {
			vec3 u = texture(relief, q * 1.15).rgb; vec2 b = (u.xy - 0.5) * near * mix(0.10, 0.34, m.r) * (1.0 - 0.92 * m.g);
			vec3 bump = f.y > 0.7 ? vec3(b.x, 0.0, b.y) : (f.x > f.z ? vec3(0.0, b.y, b.x) : vec3(b.x, b.y, 0.0));
			c *= 1.0 + dot(bump, s) * mix(0.35, 1.5, lit);                                    // the relief, by the sun's own direction where the sun is
			float rough = clamp(m.r + (u.z - 0.5) * 0.30 * (1.0 - m.g * 0.5), 0.04, 1.0); float f0 = 0.04;
			if (wet.w > 0.0 && facing.y > 0.7) {                                                   // splashed stone: darker, and a mirror where it's pooled
				float edge = max(abs(at.x) - wet.x, max(at.z - wet.y, wet.z - at.z));
				float w = smoothstep(0.35, 0.80, texture(grain, at.xz * 0.21).b * 0.75 + texture(grain, at.xz * 0.9).g * 0.25 + 0.42 - edge * 0.62) * wet.w * step(-0.02, edge);
				c *= mix(vec3(1.0), vec3(0.74, 0.70, 0.70), w); rough = mix(rough, 0.07, w); n = normalize(n + bump * (1.0 - w));
			} else { n = normalize(n + bump * (0.35 + rough)); }
			float nv = clamp(dot(-v, n), 0.02, 1.0); vec3 tone = c / max(max(c.r, max(c.g, c.b)), 0.05);
			float fr = f0 + (1.0 - f0) * pow(1.0 - nv, 5.0); float keep = (1.0 - rough) * (1.0 - rough * 0.35);
			vec3 r = reflect(v, n);
			if (rough < 0.92) {
				vec3 turns = fwidth(r); float thin = log2(max((turns.x + turns.y + turns.z) * 130.0, 1.0));     // on a thin tube the whole room's in a few dots
				vec3 seen = seen_from(at, r, max(rough * 6.5, thin));
				float k = mix(clamp(fr * (0.25 + 2.6 * keep), 0.0, 1.0) * keep * 1.25, 0.72, m.g) * shiny;
				k *= 1.0 - (1.0 - m.g) * lamp;             // (a lamp shows nothing but itself)
				c = mix(c, seen * mix(vec3(1.0), tone * 1.15, m.g), clamp(k, 0.0, 0.92));
			}
			float a2 = max(rough * rough, 0.006); float e = 2.0 / (a2 * a2 + 0.0008); float h = max(dot(n, normalize(s - v)), 0.0);     // the sun itself, in the shine
			c += beam.rgb * (pow(h, min(e, 1800.0)) * min(e * 0.05, 7.0) * mix(0.10, 0.5, m.g) * lit * (1.0 - dusk * 0.3) * keep * shiny);
		}
	}
	c = with_beams(airy_to(c, to, dist), CAMERA_POSITION_WORLD, at);
	ALBEDO = to_out(min(c, vec3(1.0)));
}
