// Level 0 (the yellow rooms): the grid of rooms and the light of its ceiling fixtures, worked out per pixel.
//
// Every room (cell) has a pair of 2x4 ft troffers in its ceiling. Rather than hundreds of real lights (the
// browser renderer gives an object four at most), each surface asks the 3x3 rooms around it: how bright is
// that room's pair (lamp_tex, written every frame from the maze's own lights, so flicker, anomalies, the
// lights going out and the red emergency all still work), and is there a wall in the way (layout_tex,
// rewritten when a wall shifts). Walls go floor to ceiling, so a wall between two rooms stops the light
// completely; light reaches a diagonal room only round a corner, through both openings.
// Then a soft bounce term (the light off yellow walls and carpet) and contact occlusion in the corners.

uniform sampler2D layout_tex : filter_nearest, repeat_disable;   // per cell: wall on +X, +Z, -X, -Z (1 = wall)
uniform sampler2D lamp_tex : filter_nearest, repeat_disable;     // per cell: rgb = colour * level / 2, a = fixture health
uniform vec2 grid_size = vec2(16.0, 16.0);
uniform float cell = 6.5;
uniform float wall_h = 2.9;
uniform float half_in = 3.13;            // cell centre to the face of its walls
uniform float lamp_power = 10.5;
uniform float bounce = 0.32;
uniform vec3 bounce_tint = vec3(1.0, 0.84, 0.55);
uniform float flutter = 1.0;             // the visual-intensity setting: how hard the sick tubes flicker
uniform int quality = 1;                 // 0 low (no specular), 1+ full
uniform vec4 occluders[4];               // xyz = feet, w = radius (0: none). Soft shadows from things standing in the light
uniform vec3 ambient_floor = vec3(0.05);  // what's left of the environment's ambient (none once the lamps are out)

const float L0_TILE = 0.6;
const float L0_PI = 3.14159265;

float l0_hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

bool l0_inside(ivec2 c) {
	return c.x >= 0 && c.y >= 0 && c.x < int(grid_size.x) && c.y < int(grid_size.y);
}

vec4 l0_walls(ivec2 c) {
	if (!l0_inside(c)) {
		return vec4(1.0);
	}
	return texelFetch(layout_tex, c, 0);
}

ivec2 l0_cell_of(vec2 xz) {
	return clamp(ivec2(floor(xz / cell + 0.5)), ivec2(0), ivec2(grid_size) - 1);
}

// The pair of fixtures in cell c: their centres snap to the 600 mm ceiling grid (same sums as Level0Look.gd).
// Returns the light-emitting rectangle (lo.xy - hi.xy in world x/z) covering both.
void l0_bar(ivec2 c, out vec2 lo, out vec2 hi) {
	vec2 cc = vec2(c) * cell;
	float xa = floor((cc.x - 1.5) / L0_TILE + 0.5) * L0_TILE;
	float xb = floor((cc.x + 1.5) / L0_TILE + 0.5) * L0_TILE;
	float zc = floor(cc.y / L0_TILE) * L0_TILE + 0.3;
	lo = vec2(xa - 0.58, zc - 0.28);
	hi = vec2(xb + 0.58, zc + 0.28);
}

// A fixture's state texel (rgb = colour * level / 2, a = health) -> its light now. h: the fixture's own hash.
// health: 1 fine, 0.5 a sick ballast (bursts of stutter), 0.15 one tube (of a pair) / one lamp (of three) dead.
vec3 l0_decode(vec4 t, float h, float dead_mul) {
	vec3 col = t.rgb * 2.0;
	if (t.a < 0.3) {
		col *= dead_mul;
	} else if (t.a < 0.62) {
		float slot = floor(TIME * 0.55 + h * 37.0);
		float burst = step(0.62, fract(sin(slot * 91.7 + h * 13.1) * 4375.85));
		float r = fract(sin(floor(TIME * 17.0) * 17.31 + h * 51.7) * 2375.13);
		col *= mix(1.0, r < 0.45 ? 0.1 : 0.85, burst * flutter);
	}
	return col;
}

// Light level of cell c's fixtures (rgb), and which of the pair is dead (a: -1 the -X one, 1 the +X one, 0 neither).
vec4 l0_lamp(ivec2 c) {
	if (!l0_inside(c)) {
		return vec4(0.0);
	}
	vec4 t = texelFetch(lamp_tex, c, 0);
	float h = l0_hash(vec2(c) + 0.37);
	float side = t.a < 0.3 ? (h < 0.5 ? -1.0 : 1.0) : 0.0;
	return vec4(l0_decode(t, h, 0.55), side);
}

bool l0_in_grid(vec2 xz) {
	vec2 lo = vec2(-0.5 * cell);
	vec2 hi = (grid_size - 0.5) * cell;
	return xz.x > lo.x && xz.y > lo.y && xz.x < hi.x && xz.y < hi.y;
}

// What one emitter does at P: Lp the nearest point of its glowing area, F the way it faces (zero: all ways),
// batwing 1 for a prismatic troffer lens. irr0: its brightness with any visibility already applied.
void l0_emit(vec3 P, vec3 N, vec3 V, float a, float f0, vec3 Lp, vec3 F, float batwing, vec3 irr0, inout vec3 direct, inout vec3 spec) {
	vec3 Ld = Lp - P;
	float d2 = dot(Ld, Ld) + 0.5;        // (+: a big soft source never gets a hot point)
	vec3 l = Ld * inversesqrt(d2);
	float ce = dot(F, F) > 0.0 ? clamp(-dot(l, F), 0.0, 1.0) : 1.0;
	ce = mix(ce, 0.7 * ce + 0.3 * sqrt(ce), batwing);
	float ndl = max(dot(N, l), 0.0);
	if (ndl <= 0.0 || ce <= 0.0) {
		return;
	}
	vec3 irr = irr0 * (ce / d2);
	direct += irr * ndl;
	if (quality > 0) {
		vec3 hv = normalize(l + V);
		float ndh = max(dot(N, hv), 0.0);
		float aw = clamp(a + 0.35 / sqrt(d2), 0.0, 1.0);     // the lamp is big: blur the highlight
		float a2 = aw * aw;
		float den = ndh * ndh * (a2 - 1.0) + 1.0;
		float D = a2 / (L0_PI * den * den);
		float vdh = max(dot(V, hv), 0.0);
		float F0 = f0 + (1.0 - f0) * pow(1.0 - vdh, 5.0);
		float G = 0.25 / max(0.1, ndl * 0.5 + 0.5);              // cheap visibility term
		spec += irr * ndl * D * F0 * G * (a * a / a2);
	}
}

float l0_ao_term(float d, float r, float k) {
	d = max(d, 0.0);
	return 1.0 - k * (1.0 - d * inversesqrt(d * d + r * r));
}

// Soft shadow of a standing figure (vertical capsule, feet at o.xyz, radius o.w, 1.9 m tall) on the ray P -> L.
float l0_occlude(vec3 P, vec3 L) {
	float s = 1.0;
	for (int i = 0; i < 4; i++) {
		vec4 o = occluders[i];
		if (o.w <= 0.0) {
			continue;
		}
		// closest approach between the segment P-L and the capsule's axis (o.y+r .. o.y+1.9-r): 2D in xz is
		// enough for an upright capsule, then check the height at that point
		vec2 d = L.xz - P.xz;
		float dd = max(dot(d, d), 1e-4);
		float t = clamp(dot(o.xz - P.xz, d) / dd, 0.0, 1.0);
		float y = mix(P.y, L.y, t);
		if (y < o.y || y > o.y + 1.95) {
			continue;
		}
		float dist = length(P.xz + d * t - o.xz);
		float pen = 0.12 + 0.35 * t;                     // wider penumbra nearer the lamp
		s *= mix(0.25, 1.0, smoothstep(o.w - pen * 0.5, o.w + pen, dist));
	}
	return s;
}

// Everything the fixtures do for a point P (world), normal N, view V:
//  direct  - irradiance from the lamps in view (white-ish, already coloured by the lamps)
//  spec    - reflected radiance (GGX, roughness widened by the lamp's size)
//  indirect- bounce irradiance (before bounce_tint)
//  ao      - contact occlusion from the walls, floor and ceiling around P
void l0_light(vec3 P, vec3 N, vec3 V, float rough, float f0, out vec3 direct, out vec3 spec, out vec3 indirect, out float ao) {
	direct = vec3(0.0);
	spec = vec3(0.0);
	indirect = vec3(0.0);
	ivec2 c = l0_cell_of(P.xz + N.xz * 0.2);
	vec2 lc = P.xz - vec2(c) * cell;
	vec4 w0 = l0_walls(c);
	vec4 wpx = l0_walls(c + ivec2(1, 0));
	vec4 wnx = l0_walls(c + ivec2(-1, 0));
	vec4 wpz = l0_walls(c + ivec2(0, 1));
	vec4 wnz = l0_walls(c + ivec2(0, -1));
	float a = max(rough * rough, 0.02);
	bool shadows = occluders[0].w > 0.0 || occluders[1].w > 0.0 || occluders[2].w > 0.0 || occluders[3].w > 0.0;
	for (int dz = -1; dz <= 1; dz++) {
		for (int dx = -1; dx <= 1; dx++) {
			ivec2 lcell = c + ivec2(dx, dz);
			vec4 lamp = l0_lamp(lcell);
			if (lamp.r + lamp.g + lamp.b < 0.003) {
				continue;
			}
			float vis = 1.0;
			if (dx != 0 && dz == 0) {
				vis = 1.0 - (dx > 0 ? w0.x : w0.z);
			} else if (dz != 0 && dx == 0) {
				vis = 1.0 - (dz > 0 ? w0.y : w0.w);
			} else if (dx != 0 && dz != 0) {
				vec4 nX = dx > 0 ? wpx : wnx;
				vec4 nZ = dz > 0 ? wpz : wnz;
				float via_x = (1.0 - (dx > 0 ? w0.x : w0.z)) * (1.0 - (dz > 0 ? nX.y : nX.w));
				float via_z = (1.0 - (dz > 0 ? w0.y : w0.w)) * (1.0 - (dx > 0 ? nZ.x : nZ.z));
				// which side of our room does the line to that lamp leave by?
				vec2 to = vec2(float(dx), float(dz)) * cell - lc;
				float tx = (float(dx) * cell * 0.5 - lc.x) / to.x;
				float tz = (float(dz) * cell * 0.5 - lc.y) / to.y;
				vis = mix(via_z, via_x, smoothstep(-0.1, 0.1, tz - tx));
			}
			float vis_b = 0.2 + 0.8 * vis;      // bounce light gets round corners a little
			vec2 lo, hi;
			l0_bar(lcell, lo, hi);
			vec3 Lp = vec3(clamp(P.x, lo.x, hi.x), wall_h - 0.012, clamp(P.z, lo.y, hi.y));
			vec3 Ld = Lp - P;
			float dh = length(Ld.xz);
			float win = 1.0 - smoothstep(3.6, 7.5, dh);
			indirect += lamp.rgb * vis_b * (1.0 - smoothstep(0.0, 7.5, dh));
			if (vis * win < 0.002 || N.y < -0.5) {
				continue;      // (nor does a downlight light the ceiling it hangs in)
			}
			vec3 irr0 = lamp.rgb * (vis * win * lamp_power);
			if (shadows) {
				irr0 *= l0_occlude(P, Lp);
			}
			l0_emit(P, N, V, a, f0, Lp, vec3(0.0, -1.0, 0.0), 1.0, irr0, direct, spec);
		}
	}
	// contact occlusion: the room's walls (where they are), the floor and the ceiling
	ao = 1.0;
	float ex = half_in - lc.x;      // distance to the +X wall face, and so on
	float wx = half_in + lc.x;
	float ez = half_in - lc.y;
	float wz = half_in + lc.y;
	if (N.y > 0.5 || N.y < -0.5) {
		float r = N.y > 0.0 ? 0.55 : 0.45;
		float k = N.y > 0.0 ? 0.5 : 0.38;
		ao *= mix(1.0, l0_ao_term(ex, r, k), w0.x);
		ao *= mix(1.0, l0_ao_term(wx, r, k), w0.z);
		ao *= mix(1.0, l0_ao_term(ez, r, k), w0.y);
		ao *= mix(1.0, l0_ao_term(wz, r, k), w0.w);
	} else {
		ao *= l0_ao_term(P.y, 0.5, 0.42);
		ao *= l0_ao_term(wall_h - P.y, 0.4, 0.3);
		if (abs(N.x) > 0.5) {
			ao *= mix(1.0, l0_ao_term(ez, 0.5, 0.4), w0.y);
			ao *= mix(1.0, l0_ao_term(wz, 0.5, 0.4), w0.w);
		} else {
			ao *= mix(1.0, l0_ao_term(ex, 0.5, 0.4), w0.x);
			ao *= mix(1.0, l0_ao_term(wx, 0.5, 0.4), w0.z);
		}
	}
}


// ======================================================================== the rooms outside the grid
// The office, the corridors, the hall, the maintenance wing: rectangular rooms, each with its fixtures on a
// regular lattice (a "set": rows of troffers, a line of strip lights, the office's windows, a bulb). A point
// in a room asks the 3x3 fixtures of each of its room's sets nearest it (the lattice makes that a lookup, not
// a search), plus - near a doorway - the fixtures of the room beyond, seen through the opening. Fixture
// states (level, colour, health) live in one atlas, rl_lamps, written every frame from the zone's own lamps.

uniform sampler2D rl_lamps : filter_nearest, repeat_disable;
uniform int rl_rooms = 0;
uniform vec4 rl_room[12];      // inside faces of the walls: x0, z0, x1, z1
uniform vec4 rl_room_b[12];    // rgb: bounce colour (tint * strength), a: ceiling height
uniform int rl_sets = 0;
uniform vec4 rl_set_a[16];     // fixture (0, 0) at x, z; spacing x, z
uniform vec4 rl_set_b[16];     // count x, z; its first texel in the atlas
uniform vec4 rl_set_c[16];     // glowing area: centre height, half size along u, along w; room
uniform vec4 rl_set_d[16];     // orient (0 ceiling u=x, 1 ceiling u=z, 2..5 a wall facing +x -x +z -z), emitter (0 lens, 1 bulb, 2 diffuse), power, snap to the 600 grid
uniform int rl_portals = 0;
uniform vec4 rl_portal_a[8];   // axis (0: in the plane x = c, 1: z = c), c, opening from, to
uniform vec4 rl_portal_b[8];   // room, other room, sill, head
uniform vec4 rl_pillar_a = vec4(0.0);   // pillar (0, 0) at x, z; step; half width (0: no pillars)
uniform vec4 rl_pillar_b = vec4(0.0);   // count x, z; first texel in the atlas (a = 1 where one stands)
uniform int rl_pillar_room = -1;
uniform vec4 wet_spot = vec4(0.0, 0.0, 0.0, 0.0);   // the hall's soaked patch: x, z, radius, how wet

int rl_room_of(vec2 q) {
	int best = -1;
	float bd = 1e9;
	for (int i = 0; i < 12; i++) {
		if (i >= rl_rooms) {
			break;
		}
		vec4 r = rl_room[i];
		vec2 d = max(max(r.xy - q, q - r.zw), vec2(0.0));
		float dd = dot(d, d);
		if (dd < bd) {
			bd = dd;
			best = i;
		}
	}
	return best;
}

// fixture q of set s: the centre of its glowing area (snapped to the ceiling grid like the fixtures are built)
vec3 rl_centre(int s, ivec2 q) {
	vec4 A = rl_set_a[s];
	vec4 D = rl_set_d[s];
	vec2 cc = A.xy + vec2(q) * A.zw;
	if (D.w > 0.5) {
		if (D.x < 0.5) {
			cc = vec2(floor(cc.x / L0_TILE + 0.5) * L0_TILE, floor(cc.y / L0_TILE) * L0_TILE + 0.3);
		} else {
			cc = vec2(floor(cc.x / L0_TILE) * L0_TILE + 0.3, floor(cc.y / L0_TILE + 0.5) * L0_TILE);
		}
	}
	return vec3(cc.x, rl_set_c[s].x, cc.y);
}

// the nearest point of fixture area (centre C) to P, and the way it faces
vec3 rl_point(int s, vec3 C, vec3 P, out vec3 F) {
	vec4 Cs = rl_set_c[s];
	int o = int(rl_set_d[s].x + 0.5);
	int em = int(rl_set_d[s].y + 0.5);
	vec3 Lp;
	if (o == 0) {
		Lp = vec3(clamp(P.x, C.x - Cs.y, C.x + Cs.y), C.y, clamp(P.z, C.z - Cs.z, C.z + Cs.z));
		F = vec3(0.0, -1.0, 0.0);
	} else if (o == 1) {
		Lp = vec3(clamp(P.x, C.x - Cs.z, C.x + Cs.z), C.y, clamp(P.z, C.z - Cs.y, C.z + Cs.y));
		F = vec3(0.0, -1.0, 0.0);
	} else if (o <= 3) {
		Lp = vec3(C.x, clamp(P.y, C.y - Cs.z, C.y + Cs.z), clamp(P.z, C.z - Cs.y, C.z + Cs.y));
		F = vec3(o == 2 ? 1.0 : -1.0, 0.0, 0.0);
	} else {
		Lp = vec3(clamp(P.x, C.x - Cs.y, C.x + Cs.y), clamp(P.y, C.y - Cs.z, C.y + Cs.z), C.z);
		F = vec3(0.0, 0.0, o == 4 ? 1.0 : -1.0);
	}
	if (em == 1) {
		F = vec3(0.0);
	}
	return Lp;
}

float rl_portal_vis(int pi, vec3 P, vec3 L) {
	vec4 pa = rl_portal_a[pi];
	vec4 pb = rl_portal_b[pi];
	bool on_x = pa.x < 0.5;
	float p0 = on_x ? P.x : P.z;
	float l0 = on_x ? L.x : L.z;
	float den = l0 - p0;
	if (abs(den) < 1e-4) {
		return 0.0;
	}
	float t = (pa.y - p0) / den;
	if (t <= 0.0 || t >= 1.0) {
		return 0.0;
	}
	vec3 X = mix(P, L, t);
	float along = on_x ? X.z : X.x;
	float m = 0.1;
	return smoothstep(pa.z - m, pa.z + m, along) * (1.0 - smoothstep(pa.w - m, pa.w + m, along))
		* smoothstep(pb.z - m, pb.z + m, X.y) * (1.0 - smoothstep(pb.w - m, pb.w + m, X.y));
}

// the hall's pillars: the shadow of the one nearest the middle of the line P -> L
float rl_pillar_shadow(vec3 P, vec3 L) {
	vec2 m = (P.xz + L.xz) * 0.5;
	ivec2 k = ivec2(floor((m - rl_pillar_a.xy) / rl_pillar_a.z + 0.5));
	ivec2 n = ivec2(rl_pillar_b.xy + 0.5);
	if (k.x < 0 || k.y < 0 || k.x >= n.x || k.y >= n.y) {
		return 1.0;
	}
	if (texelFetch(rl_lamps, ivec2(rl_pillar_b.zw + 0.5) + k, 0).a < 0.5) {
		return 1.0;
	}
	vec2 c = rl_pillar_a.xy + vec2(k) * rl_pillar_a.z;
	vec2 d = L.xz - P.xz;
	float len = max(length(d), 1e-3);
	float t = clamp(dot(c - P.xz, d) / (len * len), 0.0, 1.0);
	float dist = length(P.xz + d * t - c);
	float r = rl_pillar_a.w * 1.1;
	float pen = 0.04 + 0.9 * t / max(1.0 - t, 0.15) * 0.25;         // soft where the pillar is far from P
	float lit = smoothstep(r - pen * 0.5, r + pen, dist);
	return mix(1.0, mix(0.12, 1.0, lit), smoothstep(0.2, 0.45, t * len));
}

// all of set s's fixtures near P (through portal pi, or -1 in the same room)
void rl_set_light(int s, int pi, bool pillars, bool shadows, vec3 P, vec3 N, vec3 V, float a, float f0, float mirror,
		inout vec3 direct, inout vec3 spec, inout vec3 indirect) {
	vec4 A = rl_set_a[s];
	vec4 B = rl_set_b[s];
	ivec2 n = ivec2(B.xy + 0.5);
	vec2 sp = max(A.zw, vec2(0.01));
	// the 3x3 fixtures round the nearest; on LOW the 2x2 round P (half the work, the pools a little tighter)
	bool full = quality > 0;
	ivec2 k = full ? clamp(ivec2(floor((P.xz - A.xy) / sp + 0.5)), ivec2(0), n - 1)
		: clamp(ivec2(floor((P.xz - A.xy) / sp)), ivec2(0), n - 1);
	int d0 = full ? -1 : 0;
	vec2 w_lo = full ? sp * 0.9 : sp * 0.45;
	vec2 w_hi = full ? sp * 1.5 : sp * 1.0;
	float power = rl_set_d[s].z * (full ? 1.0 : 1.12);
	float batwing = rl_set_d[s].y < 0.5 ? 1.0 : 0.0;
	bool down = rl_set_d[s].x < 1.5 && rl_set_d[s].y != 1.0;
	bool no_direct = down && N.y < -0.5;       // a downlight never lights the ceiling it hangs in
	float rel = power / lamp_power;
	ivec2 base = ivec2(B.zw + 0.5);
	// (LOW: the bounce is a smooth blend of the four, scaled to what all nine would have given)
	vec2 fb = clamp((P.xz - A.xy) / sp - vec2(k), 0.0, 1.0);
	float kb = (n.x > 1 ? 1.6 : 1.0) * (n.y > 1 ? 1.6 : 1.0);
	for (int dz = d0; dz <= 1; dz++) {
		for (int dx = d0; dx <= 1; dx++) {
			ivec2 q = k + ivec2(dx, dz);
			if (q.x < 0 || q.y < 0 || q.x >= n.x || q.y >= n.y) {
				continue;
			}
			ivec2 tx = base + q;
			vec4 st = texelFetch(rl_lamps, tx, 0);
			vec3 rgb = l0_decode(st, l0_hash(vec2(tx) + 0.91), 0.66);
			if (rgb.r + rgb.g + rgb.b < 0.003) {
				continue;
			}
			vec3 C = rl_centre(s, q);
			if (mirror > 0.0 && batwing > 0.5 && rl_set_d[s].x < 1.5 && pi < 0) {
				// standing water: the lens itself, mirrored, where the reflected ray meets it
				vec3 R = reflect(-V, N);
				if (R.y > 0.05) {
					float t = (C.y - P.y) / R.y;
					vec2 hp = P.xz + R.xz * t;
					vec2 hs = rl_set_d[s].x < 0.5 ? rl_set_c[s].yz : rl_set_c[s].zy;
					vec2 dd = abs(hp - C.xz) - hs;
					float m = 0.015 + sqrt(a) * 0.3 * t;
					float hit = (1.0 - smoothstep(-m, m, dd.x)) * (1.0 - smoothstep(-m, m, dd.y));
					float fres = 0.02 + 0.98 * pow(1.0 - max(dot(N, V), 0.0), 5.0);
					spec += rgb * (4.4 * hit * fres * mirror);
				}
			}
			vec2 dc = abs(P.xz - C.xz);
			float win = 1.0;
			if (n.x > 1) {
				win *= 1.0 - smoothstep(w_lo.x, w_hi.x, dc.x);
			}
			if (n.y > 1) {
				win *= 1.0 - smoothstep(w_lo.y, w_hi.y, dc.y);
			}
			vec3 F;
			vec3 Lp = rl_point(s, C, P, F);
			float vis = pi >= 0 ? rl_portal_vis(pi, P, Lp) : 1.0;
			float dh = length(Lp.xz - P.xz);
			if (full) {
				indirect += rgb * (rel * win * (pi >= 0 ? vis * 0.8 + 0.1 : 1.0) * (1.0 - smoothstep(0.0, 7.5, dh)));
			} else {
				float wb = (n.x > 1 ? (dx == 0 ? 1.0 - fb.x : fb.x) : 1.0) * (n.y > 1 ? (dz == 0 ? 1.0 - fb.y : fb.y) : 1.0);
				indirect += rgb * (rel * wb * kb * (pi >= 0 ? vis : 1.0) * (1.0 - smoothstep(4.0, 9.0, dh)));
			}
			if (win * vis < 0.002 || no_direct) {
				continue;
			}
			vec3 irr0 = rgb * (power * win * vis);
			if (shadows) {
				irr0 *= l0_occlude(P, Lp);
			}
			if (pillars) {
				irr0 *= rl_pillar_shadow(P, Lp);
			}
			l0_emit(P, N, V, a, f0, Lp, F, batwing, irr0, direct, spec);
		}
	}
}

float rl_ao_side(float d, float r, float k) {
	return d < 0.0 ? 1.0 : l0_ao_term(d, r, k);
}

// The same outputs as l0_light, for a point outside the grid. Q: P nudged off its surface (finds the room).
void rl_light(vec3 P, vec3 Q, vec3 N, vec3 V, float rough, float f0, float mirror, out vec3 direct, out vec3 spec, out vec3 indirect,
		out float ao, out vec3 bounce_col) {
	direct = vec3(0.0);
	spec = vec3(0.0);
	indirect = vec3(0.0);
	ao = 1.0;
	bounce_col = bounce * bounce_tint;
	int r = rl_room_of(Q.xz);
	if (r < 0) {
		return;
	}
	float a = max(rough * rough, 0.02);
	bool shadows = occluders[0].w > 0.0 || occluders[1].w > 0.0 || occluders[2].w > 0.0 || occluders[3].w > 0.0;
	bool pillars = r == rl_pillar_room && rl_pillar_a.w > 0.0;
	bool pillar_shadows = pillars && quality > 0;
	for (int s = 0; s < 16; s++) {
		if (s >= rl_sets) {
			break;
		}
		if (int(rl_set_c[s].w + 0.5) == r) {
			rl_set_light(s, -1, pillar_shadows, shadows, P, N, V, a, f0, mirror, direct, spec, indirect);
		}
	}
	// near a doorway: the next room's light, through it
	for (int pi = 0; pi < 8; pi++) {
		if (pi >= rl_portals || quality == 0) {
			break;
		}
		vec4 pa = rl_portal_a[pi];
		vec4 pb = rl_portal_b[pi];
		int r0 = int(pb.x + 0.5);
		int r1 = int(pb.y + 0.5);
		if (r0 != r && r1 != r) {
			continue;
		}
		int other = r0 == r ? r1 : r0;
		vec2 c = pa.x < 0.5 ? vec2(pa.y, clamp(P.z, pa.z, pa.w)) : vec2(clamp(P.x, pa.z, pa.w), pa.y);
		if (length(P.xz - c) > 7.0) {
			continue;
		}
		for (int s = 0; s < 16; s++) {
			if (s >= rl_sets) {
				break;
			}
			if (int(rl_set_c[s].w + 0.5) == other) {
				rl_set_light(s, pi, false, shadows, P, N, V, a, f0, 0.0, direct, spec, indirect);
			}
		}
	}
	vec4 R = rl_room[r];
	vec4 Rb = rl_room_b[r];
	bounce_col = Rb.rgb;
	if (mirror > 0.0) {
		// ...and the ceiling round them, dimly
		float fres = 0.02 + 0.98 * pow(1.0 - max(dot(N, V), 0.0), 5.0);
		spec += indirect * bounce_col * (0.9 * fres * mirror);
	}
	float hgt = Rb.a;
	float ex = R.z - P.x;
	float wx = P.x - R.x;
	float ez = R.w - P.z;
	float wz = P.z - R.y;
	if (N.y > 0.5 || N.y < -0.5) {
		float rr = N.y > 0.0 ? 0.55 : 0.45;
		float k = N.y > 0.0 ? 0.5 : 0.38;
		ao *= rl_ao_side(ex, rr, k) * rl_ao_side(wx, rr, k) * rl_ao_side(ez, rr, k) * rl_ao_side(wz, rr, k);
		if (pillars) {
			ivec2 kq = ivec2(floor((P.xz - rl_pillar_a.xy) / rl_pillar_a.z + 0.5));
			ivec2 n = ivec2(rl_pillar_b.xy + 0.5);
			if (kq.x >= 0 && kq.y >= 0 && kq.x < n.x && kq.y < n.y
					&& texelFetch(rl_lamps, ivec2(rl_pillar_b.zw + 0.5) + kq, 0).a > 0.5) {
				vec2 c = rl_pillar_a.xy + vec2(kq) * rl_pillar_a.z;
				float d = length(max(abs(P.xz - c) - rl_pillar_a.w, vec2(0.0)));
				ao *= l0_ao_term(d, rr, k);
			}
		}
	} else {
		ao *= l0_ao_term(P.y, 0.5, 0.42);
		ao *= l0_ao_term(hgt - P.y, 0.4, 0.3);
		if (abs(N.x) > 0.5) {
			ao *= rl_ao_side(ez, 0.5, 0.4) * rl_ao_side(wz, 0.5, 0.4);
		} else {
			ao *= rl_ao_side(ex, 0.5, 0.4) * rl_ao_side(wx, 0.5, 0.4);
		}
	}
}

// distance from P to the nearest wall foot (for the grime along the skirting)
float l0_edge(vec3 P) {
	if (l0_in_grid(P.xz)) {
		ivec2 c = l0_cell_of(P.xz);
		vec4 w = l0_walls(c);
		vec2 lc = P.xz - vec2(c) * cell;
		float edge = 9.0;
		edge = mix(edge, half_in - lc.x, w.x);
		edge = min(edge, mix(9.0, half_in + lc.x, w.z));
		edge = min(edge, mix(9.0, half_in - lc.y, w.y));
		edge = min(edge, mix(9.0, half_in + lc.y, w.w));
		return edge;
	}
	int r = rl_room_of(P.xz);
	if (r < 0) {
		return 9.0;
	}
	vec4 R = rl_room[r];
	float e = 9.0;
	for (int i = 0; i < 4; i++) {
		float d = i == 0 ? R.z - P.x : (i == 1 ? P.x - R.x : (i == 2 ? R.w - P.z : P.z - R.y));
		if (d >= 0.0) {
			e = min(e, d);
		}
	}
	return e;
}
