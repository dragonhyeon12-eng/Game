shader_type spatial;
render_mode unshaded, cull_back;
// The prismatic lens of a 2x4 ft troffer. How bright (and what colour) comes from lamp_tex, the same data the
// rooms are lit with, so a dead, flickering or red fixture looks exactly as dead, flickering or red as the
// light it throws. Three tubes show through as soft bands; the lens has a fine prism texture; dead tubes
// show their blackened ends.

#include "res://scripts/world/level0_grid.gdshaderinc"

uniform float glow = 5.5;
uniform int tubes = 3;      // 3 a troffer, 1 a batten
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Outside the grid: which fixture of which set this lens belongs to (its state texel and hash).
bool rl_lens(vec3 p, out vec4 st, out float h) {
	int r = rl_room_of(p.xz);
	for (int s = 0; s < 16; s++) {
		if (s >= rl_sets) {
			break;
		}
		if (int(rl_set_c[s].w + 0.5) != r || rl_set_d[s].y > 0.5) {
			continue;
		}
		vec4 A = rl_set_a[s];
		vec4 B = rl_set_b[s];
		ivec2 n = ivec2(B.xy + 0.5);
		ivec2 k = clamp(ivec2(floor((p.xz - A.xy) / max(A.zw, vec2(0.01)) + 0.5)), ivec2(0), n - 1);
		vec3 C = rl_centre(s, k);
		vec2 hs = rl_set_d[s].x < 0.5 ? rl_set_c[s].yz : rl_set_c[s].zy;
		if (all(lessThan(abs(p.xz - C.xz), hs + 0.1)) && abs(p.y - C.y) < 0.2) {
			ivec2 tx = ivec2(B.zw + 0.5) + k;
			st = texelFetch(rl_lamps, tx, 0);
			h = l0_hash(vec2(tx) + 0.91);
			return true;
		}
	}
	st = vec4(0.0);
	h = 0.0;
	return false;
}

void fragment() {
	vec4 lamp;
	float on = 1.0;
	float dead_tube = -1.0;
	if (l0_in_grid(wp.xz)) {
		ivec2 c = l0_cell_of(wp.xz);
		lamp = l0_lamp(c);
		float side = wp.x < float(c.x) * cell ? -1.0 : 1.0;
		on = lamp.a == side ? 0.0 : 1.0;
	} else {
		vec4 st;
		float h;
		bool found = rl_lens(wp, st, h);
		lamp = vec4(found ? l0_decode(st, h, 1.0) : vec3(0.0), 0.0);
		if (found && st.a < 0.3) {
			dead_tube = floor(h * float(tubes));
		}
	}
	vec2 f = UV;                            // u along the fixture, v across
	float tube_glow = 0.0;
	float tw = tubes > 1 ? 0.085 : 0.3;
	for (int i = 0; i < 3; i++) {
		if (i >= tubes) {
			break;
		}
		float v0 = tubes > 1 ? 0.22 + 0.28 * float(i) : 0.5;
		tube_glow += exp(-pow((f.y - v0) / tw, 2.0)) * (float(i) == dead_tube ? 0.0 : 1.0);
	}
	float ends = smoothstep(0.0, 0.08, f.x) * smoothstep(0.0, 0.08, 1.0 - f.x);
	float edge = smoothstep(0.0, 0.05, f.y) * smoothstep(0.0, 0.05, 1.0 - f.y);
	// prisms: a fine square pyramid texture, fading out before it can shimmer
	vec2 pg = f * vec2(220.0, 110.0);
	float fw = max(fwidth(pg.x), fwidth(pg.y));
	float prism = 1.0 + 0.08 * (abs(fract(pg.x) - 0.5) + abs(fract(pg.y) - 0.5) - 0.5) * (1.0 - smoothstep(0.3, 0.8, fw));
	float profile = (0.62 * (dead_tube >= 0.0 ? 0.75 : 1.0) + 0.38 * tube_glow) * mix(0.75, 1.0, ends) * mix(0.8, 1.0, edge) * prism;
	vec3 lit = lamp.rgb * on * glow * profile;
	// unlit, the lens is a dull grey-white, and dead tubes have black ends
	vec3 cold = vec3(0.075, 0.074, 0.07) * prism;
	cold *= mix(0.55, 1.0, smoothstep(0.03, 0.14, f.x) * smoothstep(0.03, 0.14, 1.0 - f.x));
	ALBEDO = lit + cold * (0.4 + 0.6 * smoothstep(0.0, 0.3, 1.0 - max(lamp.r, max(lamp.g, lamp.b))));
}
