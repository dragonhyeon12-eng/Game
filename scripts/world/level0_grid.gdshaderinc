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

// Light level of cell c's fixtures (rgb), and which of the pair is dead (a: -1 the -X one, 1 the +X one, 0 neither).
vec4 l0_lamp(ivec2 c) {
	if (!l0_inside(c)) {
		return vec4(0.0);
	}
	vec4 t = texelFetch(lamp_tex, c, 0);
	vec3 col = t.rgb * 2.0;
	float side = 0.0;
	float h = l0_hash(vec2(c) + 0.37);
	if (t.a < 0.3) {
		// one of the pair is dead: half the light
		side = h < 0.5 ? -1.0 : 1.0;
		col *= 0.55;
	} else if (t.a < 0.62) {
		// a sick ballast: bursts of stutter
		float slot = floor(TIME * 0.55 + h * 37.0);
		float burst = step(0.62, fract(sin(slot * 91.7 + h * 13.1) * 4375.85));
		float r = fract(sin(floor(TIME * 17.0) * 17.31 + h * 51.7) * 2375.13);
		col *= mix(1.0, r < 0.45 ? 0.1 : 0.85, burst * flutter);
	}
	return vec4(col, side);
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
			if (vis * win < 0.002) {
				continue;
			}
			float d2 = dot(Ld, Ld) + 0.5;        // (+: a big soft source never gets a hot point)
			vec3 l = Ld * inversesqrt(d2);
			float ce = clamp(l.y, 0.0, 1.0);
			ce = 0.7 * ce + 0.3 * sqrt(ce);              // prismatic lens: a little batwing
			float ndl = max(dot(N, l), 0.0);
			if (ndl <= 0.0) {
				continue;
			}
			vec3 irr = lamp.rgb * (vis * win * lamp_power * ce / d2);
			if (shadows) {
				irr *= l0_occlude(P, Lp);
			}
			direct += irr * ndl;
			if (quality > 0) {
				vec3 hv = normalize(l + V);
				float ndh = max(dot(N, hv), 0.0);
				float aw = clamp(a + 0.35 / sqrt(d2), 0.0, 1.0);     // the lamp is big: blur the highlight
				float a2 = aw * aw;
				float den = ndh * ndh * (a2 - 1.0) + 1.0;
				float D = a2 / (L0_PI * den * den);
				float vdh = max(dot(V, hv), 0.0);
				float F = f0 + (1.0 - f0) * pow(1.0 - vdh, 5.0);
				float G = 0.25 / max(0.1, ndl * 0.5 + 0.5);              // cheap visibility term
				spec += irr * ndl * D * F * G * (a * a / a2);
			}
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
