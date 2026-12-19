shader_type spatial;
render_mode cull_back;
// Level 0's architecture: wallpaper, carpet, the lay-in ceiling, the painted trim and the troffer housings.
// Materials are projected in world space (so no seams between boxes and nothing stretches), each with its
// own physically sized texture set (tools/textures/level0_pbr.py), then broken up at room scale by a huge
// grime map: water damage wicking up from the carpet, drips down from the ceiling, damp patches, scuffs.
// Lit by the grid of fixtures (level0_grid.gdshaderinc) through EMISSION; ALBEDO and the rest still take
// any real lights (the red chase strobes, sparks, a torch).

#include "res://scripts/world/level0_grid.gdshaderinc"

uniform int kind = 0;        // 0 wallpaper, 1 carpet, 2 ceiling tiles, 3 painted trim, 4 fixture housing,
                             // 5 painted plasterboard, 6 carpet tiles, 7 concrete (blockwork walls, slab floor and soffit)
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrh_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grime_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec2 tex_size = vec2(1.0, 0.5);         // metres per texture repeat
uniform sampler2D albedo2_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;     // (concrete: the slab)
uniform sampler2D nrh2_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 tex_size2 = vec2(2.0, 2.0);
uniform vec3 paint : source_color = vec3(0.62, 0.53, 0.33);   // trim / housing colour
uniform float normal_depth = 1.0;
// false: lit by ordinary lamps instead (the shader's own light off)
uniform bool grid_lit = true;
// ...and take the colour each box was built with, relative to the colour the texture was made for
uniform bool vertex_tint = false;
uniform vec3 ref_tint = vec3(1.0);
uniform vec3 ref_tint2 = vec3(1.0);
uniform vec3 tint_ratio = vec3(1.0);

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 unpack_n(vec4 t) {
	vec2 xy = (t.rg * 2.0 - 1.0) * normal_depth;
	return normalize(vec3(xy, sqrt(max(1.0 - dot(xy, xy), 0.0))));
}

// rotate tile-local uv (0..1) by r quarter turns
vec2 quarter(vec2 f, float r) {
	if (r < 1.0) return f;
	if (r < 2.0) return vec2(1.0 - f.y, f.x);
	if (r < 3.0) return vec2(1.0 - f.x, 1.0 - f.y);
	return vec2(f.y, 1.0 - f.x);
}
vec2 quarter_d(vec2 d, float r) {
	if (r < 1.0) return d;
	if (r < 2.0) return vec2(-d.y, d.x);
	if (r < 3.0) return -d;
	return vec2(d.y, -d.x);
}

void fragment() {
	vec3 N = normalize(wn);
	vec3 P = wp;
	vec3 V = normalize(CAMERA_POSITION_WORLD - P);
	// world projection: u runs to the viewer's right on every face (so the paper's pattern isn't mirrored)
	vec3 T;
	vec3 B;
	vec2 uv;
	if (abs(N.y) > 0.5) {
		if (N.y > 0.0) {
			uv = vec2(P.x, -P.z);
			T = vec3(1.0, 0.0, 0.0);
			B = vec3(0.0, 0.0, -1.0);
		} else {
			uv = vec2(P.x, P.z);
			T = vec3(1.0, 0.0, 0.0);
			B = vec3(0.0, 0.0, 1.0);
		}
	} else if (abs(N.x) > abs(N.z)) {
		float s = sign(N.x);
		uv = vec2(-s * P.z, P.y);
		T = vec3(0.0, 0.0, -s);
		B = vec3(0.0, 1.0, 0.0);
	} else {
		float s = sign(N.z);
		uv = vec2(s * P.x, P.y);
		T = vec3(s, 0.0, 0.0);
		B = vec3(0.0, 1.0, 0.0);
	}

	vec3 alb;
	vec3 nt = vec3(0.0, 0.0, 1.0);
	float rough = 0.85;
	float f0 = 0.04;
	float extra_ao = 1.0;
	float mirror = 0.0;           // standing water (the hall's soaked patch)
	// room-scale variation, from two huge non-matching samples so it never visibly repeats
	vec4 g1 = texture(grime_tex, uv / 9.7 + vec2(0.13, 0.71));
	vec4 g2 = texture(grime_tex, vec2(uv.y, -uv.x) / 23.3 + vec2(0.41, 0.07));
	float blot = g1.r * 0.6 + g2.r * 0.4;

	if (kind == 0) {
		// ---- wallpaper
		vec2 tuv = vec2(uv.x / tex_size.x, -uv.y / tex_size.y);
		alb = texture(albedo_tex, tuv).rgb;
		vec4 t = texture(nrh_tex, tuv);
		nt = unpack_n(t);
		rough = t.b;
		// faded and yellowed unevenly
		alb *= mix(0.86, 1.07, blot);
		alb = mix(alb, alb * vec3(0.97, 0.94, 0.8), smoothstep(0.55, 0.8, g2.a) * 0.6);
		// water wicked up from the carpet: a stained band along the floor with a dark tide line on top
		float wet = smoothstep(0.42, 0.62, texture(grime_tex, vec2(uv.x / 31.0, 0.37)).r);
		float tide = 0.07 + 0.42 * pow(texture(grime_tex, vec2(uv.x / 3.7, 0.61)).g, 1.6) * wet;
		float below = 1.0 - smoothstep(tide - 0.015, tide + 0.01, P.y);
		float line = exp(-pow((P.y - tide) / 0.011, 2.0)) * wet;
		alb *= mix(vec3(1.0), vec3(0.8, 0.72, 0.55), below * (0.35 + 0.65 * wet));
		alb *= 1.0 - 0.28 * line;
		rough = mix(rough, 0.6, below * wet * 0.5);
		// rust-brown drips from the ceiling void, here and there
		if (quality > 0) {
			float streak = texture(grime_tex, vec2(uv.x / 2.3, P.y / 41.0)).b;
			float leak = smoothstep(0.62, 0.8, texture(grime_tex, vec2(uv.x / 17.0 + 0.3, 0.13)).g);
			float drip = smoothstep(0.62, 0.86, streak) * leak * smoothstep(0.3, 2.6, P.y);
			alb *= mix(vec3(1.0), vec3(0.74, 0.62, 0.42), drip * 0.75);
		}
		// scuffs from chairs and shoes along the bottom
		float scuff = smoothstep(0.78, 0.9, g1.a) * (1.0 - smoothstep(0.15, 0.85, P.y));
		alb *= 1.0 - 0.16 * scuff;
	} else if (kind == 1) {
		// ---- carpet: two samples at unrelated scales and angles, mixed by a slow field (no tiling grid)
		vec2 tuv = uv / tex_size;
		vec2 ruv = mat2(vec2(0.799, 0.602), vec2(-0.602, 0.799)) * uv / (tex_size * 1.37) + vec2(0.31, 0.17);
		vec3 a1 = texture(albedo_tex, tuv).rgb;
		vec4 t1 = texture(nrh_tex, tuv);
		float m = smoothstep(0.3, 0.7, g1.a);
		if (quality > 0) {
			vec3 a2 = texture(albedo_tex, ruv).rgb;
			vec4 t2 = texture(nrh_tex, ruv);
			alb = mix(a1, a2, m);
			vec4 t = mix(t1, t2, m);
			nt = unpack_n(t);
			rough = t.b;
		} else {
			alb = a1;
			nt = unpack_n(t1);
			rough = t1.b;
		}
		alb *= mix(0.82, 1.1, blot);
		// damp patches, darker, with a dried tide-line ring where an old one shrank back
		float field = g1.g * 0.75 + g2.g * 0.25 + (g1.a - 0.5) * 0.08;
		float damp = smoothstep(0.63, 0.8, field);
		float ring = exp(-pow((field - 0.61) / 0.014, 2.0)) * (1.0 - damp);
		alb *= mix(vec3(1.0), vec3(0.76, 0.7, 0.6), damp);
		alb *= 1.0 - 0.06 * ring;
		rough = mix(rough, 0.72, damp);
		nt = normalize(mix(nt, vec3(0.0, 0.0, 1.0), damp * 0.5));     // matted down
		// grime along the skirting, where nobody's vacuumed
		alb *= mix(0.8, 1.0, smoothstep(0.02, 0.4, l0_edge(P)));
		// the soaked patch: dark, matted flat, and wet enough to mirror the lamps
		if (wet_spot.w > 0.0 && length(P.xz - wet_spot.xy) < wet_spot.z * 2.0) {
			vec4 gw = texture(grime_tex, P.xz / 6.1 + vec2(0.27, 0.6));
			float wr = length((P.xz - wet_spot.xy) * vec2(1.0, 1.3)) / wet_spot.z + (gw.r - 0.5) * 0.7 + (g1.r - 0.5) * 0.25;
			float soak = 1.0 - smoothstep(0.8, 1.0, wr);
			float pool = (1.0 - smoothstep(0.38, 0.52, wr + (gw.g - 0.5) * 0.25)) * wet_spot.w;
			float rim = exp(-pow((wr - 1.02) / 0.04, 2.0)) * (1.0 - soak);
			alb *= mix(vec3(1.0), vec3(0.62, 0.56, 0.47), soak * wet_spot.w);
			alb *= mix(vec3(1.0), vec3(0.78, 0.74, 0.66), pool);
			alb *= 1.0 - 0.1 * rim * wet_spot.w;
			rough = mix(rough, 0.45, soak * wet_spot.w);
			rough = mix(rough, 0.05, pool);
			nt = normalize(mix(nt, vec3(0.0, 0.0, 1.0), max(soak * 0.6, pool)));
			mirror = pool;
		}
	} else if (kind == 2) {
		// ---- 600 mm lay-in tiles on an exposed tee grid. Each tile turned at random (as they get installed);
		// a few yellowed, a few water-stained, the odd one sagging or gone.
		vec2 t = uv / L0_TILE;
		vec2 id = floor(t);
		vec2 f = t - id;
		float h1 = l0_hash(id);
		float h2 = l0_hash(id + 17.3);
		float h3 = l0_hash(id + 41.9);
		float r = floor(h1 * 4.0);
		vec2 tf = quarter(f, r);
		vec2 dx = quarter_d(dFdx(t), r);
		vec2 dy = quarter_d(dFdy(t), r);
		alb = textureGrad(albedo_tex, tf, dx, dy).rgb;
		vec4 tn = textureGrad(nrh_tex, tf, dx, dy);
		nt = unpack_n(tn);
		// undo the quarter turn for the normal
		vec2 nxy = nt.xy;
		if (r >= 1.0 && r < 2.0) nxy = vec2(nxy.y, -nxy.x);
		else if (r >= 2.0 && r < 3.0) nxy = -nxy;
		else if (r >= 3.0) nxy = vec2(-nxy.y, nxy.x);
		nt = vec3(nxy, nt.z);
		rough = tn.b;
		alb *= 0.93 + 0.1 * h2;
		alb = mix(alb, alb * vec3(1.0, 0.93, 0.78), smoothstep(0.6, 1.0, h3) * 0.6 + blot * 0.25);
		// water-stained tiles: a soft brown bloom spreading from where the drip landed, its edge a little darker
		if (h2 > 0.955) {
			vec2 ctr = vec2(0.25 + 0.5 * h1, 0.25 + 0.5 * h3);
			float rad = 0.18 + 0.22 * fract(h1 * 7.3);
			float n = texture(grime_tex, f * 0.35 + vec2(h1, h3)).a - 0.5;
			float r = length(f - ctr) / rad + n * 0.5;
			float fill = 1.0 - smoothstep(0.75, 1.0, r);
			float rim = exp(-pow((r - 0.97) / 0.07, 2.0));
			alb *= mix(vec3(1.0), vec3(0.86, 0.78, 0.62), fill * (0.5 + 0.5 * fract(h3 * 5.1)));
			alb *= mix(vec3(1.0), vec3(0.8, 0.7, 0.52), rim * 0.6);
		}
		// the leak over the soaked patch: tiles browned right through, a tide line round them
		if (wet_spot.w > 0.0 && length(P.xz - wet_spot.xy) < wet_spot.z * 2.0) {
			float wr = length((P.xz - wet_spot.xy) * vec2(1.0, 1.35)) / (wet_spot.z * 0.8) + (g1.r - 0.5) * 0.6;
			float fill = 1.0 - smoothstep(0.7, 1.0, wr);
			float rim = exp(-pow((wr - 1.0) / 0.06, 2.0));
			alb *= mix(vec3(1.0), vec3(0.62, 0.5, 0.32), fill * wet_spot.w * (0.7 + 0.3 * h2));
			alb *= mix(vec3(1.0), vec3(0.7, 0.58, 0.38), rim * wet_spot.w);
		}
		// a missing tile: the dark of the void above, the odd pipe catching a little light
		if (h3 > 0.9985) {
			alb = vec3(0.04, 0.035, 0.028) * (0.6 + 0.8 * smoothstep(0.3, 0.7, f.y) * (1.0 - smoothstep(0.7, 1.0, f.y)));
			nt = vec3(0.0, 0.0, 1.0);
		}
		// the tee: 24 mm flange, painted steel, the tile's edge shadowed next to it
		float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
		float aa = max(fwidth(e) * 0.8, 1e-4);
		float tee = 1.0 - smoothstep(0.02 - aa, 0.02 + aa, e);
		extra_ao = mix(0.72, 1.0, smoothstep(0.02, 0.07, e));
		alb = mix(alb, vec3(0.78, 0.76, 0.7) * (0.92 + 0.16 * blot), tee);
		nt = normalize(mix(nt, vec3(0.0, 0.0, 1.0), tee));
		rough = mix(rough, 0.45, tee);
		extra_ao = mix(extra_ao, 1.0, tee);
	} else if (kind == 5) {
		// ---- the office's walls: rollered emulsion on plasterboard, scuffed at chair height, grubby by the doors
		vec2 tuv = vec2(uv.x / tex_size.x, -uv.y / tex_size.y);
		alb = texture(albedo_tex, tuv).rgb;
		vec4 t = texture(nrh_tex, tuv);
		nt = unpack_n(t);
		rough = t.b;
		alb *= mix(0.94, 1.03, blot);
		float chair = exp(-pow((P.y - 0.72) / 0.12, 2.0)) * smoothstep(0.72, 0.88, g1.a);
		float low = (1.0 - smoothstep(0.0, 0.5, P.y)) * smoothstep(0.5, 0.8, g2.a);
		alb *= 1.0 - 0.1 * chair - 0.08 * low;
		rough = mix(rough, 0.55, chair);
	} else if (kind == 6) {
		// ---- carpet tiles, 500 mm, laid quarter-turned; the odd one replaced (newer, a shade off)
		vec2 t = uv / tex_size;
		vec2 id = floor(t);
		vec2 f = t - id;
		float h1 = l0_hash(id + 3.1);
		float h2 = l0_hash(id + 9.7);
		float r = mod(id.x + id.y, 2.0) + 2.0 * step(0.5, h1);     // the chequer, then either way round
		vec2 tf = quarter(f, r);
		vec2 dx = quarter_d(dFdx(t), r);
		vec2 dy = quarter_d(dFdy(t), r);
		alb = textureGrad(albedo_tex, tf, dx, dy).rgb;
		vec4 tn = textureGrad(nrh_tex, tf, dx, dy);
		nt = unpack_n(tn);
		vec2 nxy = nt.xy;
		if (r >= 1.0 && r < 2.0) nxy = vec2(nxy.y, -nxy.x);
		else if (r >= 2.0 && r < 3.0) nxy = -nxy;
		else if (r >= 3.0) nxy = vec2(-nxy.y, nxy.x);
		nt = vec3(nxy, nt.z);
		rough = tn.b;
		alb *= 0.96 + 0.06 * h2;
		if (h2 > 0.97) {
			alb *= vec3(1.06, 1.05, 1.02);
		}
		alb *= mix(0.86, 1.06, blot);
		// traffic lanes: flattened, a little shiny and grey
		float lane = smoothstep(0.6, 0.8, g2.b);
		alb = mix(alb, alb * vec3(1.04, 1.03, 1.0) + 0.012, lane * 0.6);
		rough = mix(rough, 0.8, lane);
		// coffee, long ago
		float spill = smoothstep(0.88, 0.93, texture(grime_tex, uv / 2.9 + vec2(0.55, 0.21)).g) * smoothstep(0.55, 0.75, g2.r);
		alb *= mix(vec3(1.0), vec3(0.78, 0.7, 0.6), spill);
		alb *= mix(0.84, 1.0, smoothstep(0.02, 0.35, l0_edge(P)));
	} else if (kind == 7) {
		// ---- the maintenance wing: painted blockwork walls, a power-floated slab underfoot and overhead
		if (abs(N.y) < 0.5) {
			vec2 tuv = vec2(uv.x / tex_size.x, -uv.y / tex_size.y);
			alb = texture(albedo_tex, tuv).rgb;
			vec4 t = texture(nrh_tex, tuv);
			nt = unpack_n(t);
			rough = t.b;
			alb *= mix(0.88, 1.06, blot);
			// rust weeping from the pipes and fixings, a dirty band at the floor
			float streak = texture(grime_tex, vec2(uv.x / 1.7, P.y / 23.0)).b;
			float weep = smoothstep(0.7, 0.9, streak) * smoothstep(0.62, 0.8, texture(grime_tex, vec2(uv.x / 9.0 + 0.7, 0.4)).g);
			alb *= mix(vec3(1.0), vec3(0.72, 0.58, 0.44), weep * smoothstep(0.3, 2.4, P.y) * 0.8);
			alb *= mix(0.72, 1.0, smoothstep(0.0, 0.35, P.y + (g1.a - 0.5) * 0.15));
		} else {
			vec2 tuv = uv / tex_size2;
			alb = texture(albedo2_tex, tuv).rgb;
			vec4 t = texture(nrh2_tex, tuv);
			nt = unpack_n(t);
			rough = t.b;
			alb *= mix(0.84, 1.1, blot);
			if (N.y < 0.0) {
				alb *= 0.9;
				rough = 0.85;
				nt = normalize(mix(nt, vec3(0.0, 0.0, 1.0), 0.5));
			} else {
				float oil = smoothstep(0.7, 0.85, g1.g);
				alb *= mix(vec3(1.0), vec3(0.55, 0.52, 0.48), oil);
				rough = mix(rough, 0.25, oil);
				alb *= mix(0.8, 1.0, smoothstep(0.02, 0.3, l0_edge(P)));
			}
		}
	} else {
		// ---- paint: the skirting (semi-gloss, scuffed) or a fixture's housing (baked enamel)
		alb = paint * mix(0.9, 1.05, blot);
		rough = kind == 3 ? 0.42 : 0.38;
		if (kind == 3) {
			float scuff = smoothstep(0.72, 0.86, texture(grime_tex, uv / 1.9).a);
			alb *= 1.0 - 0.3 * scuff;
			rough = mix(rough, 0.75, scuff);
		}
	}

	if (kind <= 2 || kind >= 5) {
		vec3 ref = (kind == 7 && abs(N.y) > 0.5) ? ref_tint2 : ref_tint;
		alb *= clamp(vertex_tint ? COLOR.rgb / max(ref, vec3(0.01)) : tint_ratio, vec3(0.0), vec3(2.0));
	}
	vec3 Nw = normalize(T * nt.x + B * nt.y + N * nt.z);
	ALBEDO = alb;
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(Nw, 0.0)).xyz);
	if (!grid_lit) {
		AO = extra_ao;
	} else {
		vec3 direct;
		vec3 spec;
		vec3 indirect;
		float ao;
		vec3 bounce_col = bounce * bounce_tint;
		vec3 Q = P + N * 0.2;
		if (l0_in_grid(Q.xz)) {
			l0_light(P, Nw, V, rough, f0, direct, spec, indirect, ao);
		} else {
			rl_light(P, Q, Nw, V, rough, f0, mirror, direct, spec, indirect, ao, bounce_col);
		}
		ao *= extra_ao;
		vec3 diffuse = direct * mix(1.0, ao, 0.55) + (indirect * bounce_col + ambient_floor) * ao;
		AO = 0.0;                // (no flat environment ambient on the rooms: ambient_floor above instead)
		EMISSION = alb * diffuse + spec * ao;
	}
}
