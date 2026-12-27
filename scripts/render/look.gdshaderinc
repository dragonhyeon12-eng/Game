// How the game's solid surfaces look, on every graphics setting (fast_look.gd puts it on them). It does what an ordinary
// material does - colour, relief and roughness textures, projected on so nothing stretches - and then what makes a surface
// look used: blotches and dirt at the scale of the room, smears in the shine, scratches, dust, edges that aren't
// razor sharp, shade in the corners, and the lamps showing in a polished floor.
//
//   LOW     (no LOOK_RICH)  textures are projected from one side only, the way a face points; one layer of dirt
//   MEDIUM+ (LOOK_RICH)     soft joins between projections, more layers of wear, scratches, runs, highlights
// The browser's renderer lights a thing with four lamps at most, so there, and on LOW, lamps come from a painted map of
// all of them (LOOK_BAKED: lamp_map.gdshaderinc). The desktop's, from MEDIUM up, works out every lamp for itself.
//
// What's a shortcut, so nobody takes it for more than it is: the corner shade and the lamps in the floor are read off
// a plan of the room (room_map.gd), not traced; the rounded edges only bend the light (the outline stays straight).

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
#ifdef LOOK_RICH
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;     // red, green: relief; blue: roughness
#else
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
#endif
uniform sampler2D wear_tex : hint_default_white, filter_linear_mipmap, repeat_enable;            // tools/textures/weather.py
uniform int project = 0;              // 0: the mesh's own UVs; 1: projected in the world; 2: projected on the model
uniform vec3 uv_scale = vec3(1.0);
uniform vec3 uv_offset = vec3(0.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.85;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float specular = 0.5;         // (coarse things trap light: tarmac doesn't mirror the sky)
uniform float normal_scale = 1.0;
uniform bool has_albedo = false;
uniform bool has_normal = false;
uniform bool has_rough = false;
uniform bool tinted = false;          // take each copy's own colour
uniform bool boxy = false;            // the mesh is the 1 m box everything's built from: its edges can be found and softened
uniform vec4 wear = vec4(0.5, 0.5, 0.3, 0.3);      // dirt, smears in the shine, scratches, dust / runs
uniform float haze = 0.0;             // how much the air shows the lamps in it
uniform vec4 skirting = vec4(0.0);    // colour, height in metres (Zone.skirting)
uniform bool papered = false;         // wallpaper or plaster: a wall that would have one
uniform float age = 1.0;              // how neglected this area is
#ifdef LOOK_COAT
uniform float coat = 0.0;             // a varnish or enamel on top
#endif

#include "res://scripts/render/room_map.gdshaderinc"
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY || !defined(LOOK_RICH)
#define LOOK_BAKED
#include "res://scripts/render/lamp_map.gdshaderinc"
#endif

varying vec3 world;
varying vec3 proj;                    // where on the textures
varying vec3 on;                      // where on the dirt map: metres along the thing (walls: in the world)
varying vec3 on_n;                    // the way it faces, in the same terms
varying vec3 tint;
#ifdef LOOK_RICH
varying vec4 edge;                    // boxes: where on the box in metres; w: how wide its worn edges are (0: none)
varying flat vec3 edge_half;
varying flat vec3 side_x;             // which ways the box's sides run
varying flat vec3 side_y;
varying flat vec3 side_z;
#endif

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tint = tinted ? COLOR.rgb : vec3(1.0);
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
#ifdef LOOK_RICH
	edge = vec4(0.0);
	edge_half = vec3(1.0);
	side_x = vec3(1.0, 0.0, 0.0);
	side_y = vec3(0.0, 1.0, 0.0);
	side_z = vec3(0.0, 0.0, 1.0);
#endif
	if (project == 1) {
		on = world;
		on_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	} else {
		// (each copy starts somewhere else on the dirt map, so a row of lockers isn't a row of twins)
		vec3 o = MODEL_MATRIX[3].xyz;
		on = VERTEX * size + vec3(o.x + o.y * 0.7, o.z - o.y * 0.3, o.x * 0.6 + o.z * 0.4) * 0.37;
		on_n = NORMAL;
	}
	proj = ((project == 1 ? world : VERTEX) * uv_scale + uv_offset) * vec3(1.0, -1.0, 1.0);
#ifdef LOOK_RICH
	if (boxy) {
		float big = max(size.x, max(size.y, size.z));
		float small = min(size.x, min(size.y, size.z));
		edge_half = size * 0.5 + abs(NORMAL) * 100.0;        // (a face has no edge across itself)
		edge.xyz = VERTEX * size;
		// walls and floors are many boxes end to end: a worn edge there would draw the joins
		edge.w = size.x + size.y + size.z - big - small < 1.3 ? clamp(small * 0.12, 0.0015, 0.009) : 0.0;
		side_x = MODEL_MATRIX[0].xyz / size.x;
		side_y = MODEL_MATRIX[1].xyz / size.y;
		side_z = MODEL_MATRIX[2].xyz / size.z;
	}
#endif
	if (project > 0) {
		vec3 a = abs(on_n);
		vec3 t = vec3(a.y + a.z, 0.0, -a.x);
		vec3 b = vec3(0.0, a.x + a.z, -a.y);
		if (project == 1) {
			t = inverse(MODEL_NORMAL_MATRIX) * normalize(t);
			b = inverse(MODEL_NORMAL_MATRIX) * normalize(b);
		}
		TANGENT = normalize(t);
		BINORMAL = normalize(b);
	} else {
		UV = UV * uv_scale.xy + uv_offset.xy;
	}
}

// flat coordinates on whichever side a point faces
vec2 side(vec3 p, vec3 a) {
	return a.y > a.x && a.y > a.z ? p.xz : (a.x > a.z ? vec2(-p.z, p.y) : p.xy);
}

void fragment() {
	vec3 a = abs(on_n);
	float near = 1.0 - smoothstep(9.0, 16.0, -VERTEX.z);
	vec3 up_n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;

	// ---- the material itself
	vec3 c = albedo.rgb * tint;
	vec4 relief = vec4(0.5, 0.5, 1.0, 1.0);
	vec2 uv = UV;
	if (project > 0) {
		vec3 p = proj;
#ifdef LOOK_RICH
		if (project == 2) {               // round things: the three projections run into each other
			vec3 w = pow(a, vec3(6.0));
			w /= w.x + w.y + w.z;
			if (has_albedo) {
				c *= texture(albedo_tex, vec2(-p.z, p.y)).rgb * w.x + texture(albedo_tex, p.xz).rgb * w.y + texture(albedo_tex, p.xy).rgb * w.z;
			}
			if (has_normal) {
				relief = texture(normal_tex, vec2(-p.z, p.y)) * w.x + texture(normal_tex, p.xz) * w.y + texture(normal_tex, p.xy) * w.z;
			}
		}
#endif
		uv = side(p, a);
	}
#ifdef LOOK_RICH
	if (project != 2) {
#endif
	if (has_albedo) {
		c *= texture(albedo_tex, uv).rgb;
	}
	if (has_normal) {
		relief = texture(normal_tex, uv);
	}
#ifdef LOOK_RICH
	}
#endif
	float rough = has_rough ? roughness * relief.b : roughness;
	vec3 n = NORMAL;
	if (has_normal) {
		vec2 t = (relief.rg * 2.0 - 1.0) * normal_scale;
		n = normalize(TANGENT * t.x + BINORMAL * t.y + NORMAL * sqrt(max(1.0 - dot(t, t), 0.0)));
	}

	// ---- where it stands
	vec4 plan = room_at(world, up_n);
	float above_floor = world.y - room_floor(plan);
	float corner;
	float shade = room_shade(plan, world, up_n, corner);

	// ---- years of use
	vec2 m = side(on, a);
	vec4 g = texture(wear_tex, m * 0.137 + vec2(0.13, 0.71));
	float dirt = wear.x * age;
	float blot = g.r;
#ifdef LOOK_RICH
	vec4 far_g = texture(wear_tex, vec2(m.y, -m.x) * 0.043 + vec2(0.41, 0.07));
	blot = g.r * 0.6 + far_g.r * 0.4;
	vec4 fine = texture(wear_tex, m * 1.31 + vec2(0.3, 0.2));
	float smear = mix(g.g, fine.g, 0.6 * near);
#else
	float smear = g.g;
#endif
	c *= mix(vec3(1.0), mix(vec3(0.72, 0.69, 0.64), vec3(1.07), blot), min(dirt, 1.4) * 0.8);
	rough = clamp(rough + (smear - 0.5) * 0.36 * wear.y * (0.5 + 0.5 * age), 0.05, 1.0);
	if (plan.g > 0.0) {
		// walls get dirty from the floor up; floors along their edges, where the mop doesn't reach
		float low = (abs(up_n.y) < 0.6 ? falls(max(above_floor, 0.0) * 1.4) * step(-0.1, above_floor)
				: (up_n.y > 0.6 && abs(above_floor) < 0.12 ? corner * corner : 0.0)) * (0.35 + 0.9 * blot) * dirt;
		c *= mix(vec3(1.0), vec3(0.62, 0.56, 0.48), clamp(low * 0.8, 0.0, 0.85));
		rough = mix(rough, 0.9, clamp(low, 0.0, 1.0) * 0.6);
	}
	// dust settles on whatever faces up (floors get walked on: theirs is swept into the smears)
	if (project != 1) {
		float dust = smoothstep(0.75, 0.98, up_n.y) * wear.w * age * (0.35 + 0.65 * blot);
		c = mix(c, vec3(0.44, 0.42, 0.39), dust * 0.3);
		rough = mix(rough, 0.95, dust * 0.7);
	}
#ifdef LOOK_RICH
	else if (abs(up_n.y) < 0.5 && wear.w > 0.0) {
		// runs down a wall from somewhere above
		float run = texture(wear_tex, vec2(m.x * 0.21, m.y * 0.024 + 0.4)).a;
		c *= mix(vec3(1.0), vec3(0.7, 0.62, 0.5), smoothstep(0.42, 0.85, run) * smoothstep(0.45, 0.7, far_g.r) * wear.w * age * 0.8);
	}
	// scratches: brighter on paint, and they catch the light
	float scratch = smoothstep(0.3, 0.9, fine.b) * wear.z * wear.z * near * age;
	c = mix(c, c * 1.25 + 0.03, scratch * 0.55);
	rough = clamp(rough + scratch * (rough < 0.5 ? 0.3 : -0.1), 0.05, 1.0);
#endif

	// ---- a skirting board
	if (papered && skirting.a > 0.0 && plan.g > 0.0 && abs(up_n.y) < 0.3 && above_floor < skirting.a + 0.012 && above_floor > -0.02) {
		float k = above_floor / skirting.a;
		float px = fwidth(above_floor);
		float on_it = 1.0 - smoothstep(skirting.a - px, skirting.a + px, above_floor);
		vec3 board = skirting.rgb * (0.75 + 0.5 * smear) * mix(1.0, 0.7, exp(-max(above_floor, 0.0) * 40.0));
		c = mix(c * 0.6, OUTPUT_IS_SRGB ? pow(board, vec3(1.0 / 2.2)) : board, on_it);              // (just above it, the dust on its top edge)
		rough = mix(rough, 0.42 + 0.3 * (1.0 - g.g), on_it);
		n = normalize(mix(n, NORMAL + (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz * smoothstep(0.82, 0.97, k) * 0.9, on_it * near));
	}

#ifdef LOOK_RICH
	// ---- edges knocked round
	if (edge.w > 0.0) {
		vec3 away = edge_half - abs(edge.xyz);                                    // how far in from each side
		vec3 bend = vec3(1.0) - smoothstep(vec3(0.0), vec3(max(edge.w, -VERTEX.z * 0.0016)), away);
		bend *= near * sign(edge.xyz);
		n = normalize(n + (VIEW_MATRIX * vec4(side_x * bend.x + side_y * bend.y + side_z * bend.z, 0.0)).xyz * 0.8);
		float worn = max(abs(bend.x), max(abs(bend.y), abs(bend.z))) * smoothstep(0.35, 0.75, g.g + g.r * 0.4) * wear.z * age;
		c = mix(c, c * 1.35 + 0.04, worn * 0.6);
	}
#endif

	NORMAL = n;
	ALBEDO = c;
	METALLIC = metallic;
	SPECULAR = specular;
	ROUGHNESS = rough;
	AO = shade;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 to_eye = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec3 glow = vec3(0.0);
#ifndef LOOK_RICH
	if (-VERTEX.z < 18.0)                 // (LOW: further off, the lamps in the floor are a few pixels)
#endif
	if (up_n.y > 0.7 && rough < 0.66 && plan.g > 0.0 && abs(above_floor) < 0.12) {
		glow = room_reflection(world, wn, to_eye, rough, room_ceiling(plan)) * mix(vec3(1.0), c, metallic) * shade;
	}
#ifdef LOOK_BAKED
	if (lamps) {
		vec3 shine;
		vec3 here;
		vec3 light = lamp_light_shine(world + up_n * 0.45, wn, to_eye, rough, shine, here);
		float dim = mix(1.0, shade, 0.85);
		// The air between here and there, lit by the lamps it hangs under. LOW takes it that it's as lit as the air right here,
		// which has been read already; above it, one look at the lamp map two thirds of the way.
		// (The desktop's HIGH and up do this properly, all along the way, with volumetric fog.)
		float away = min(-VERTEX.z, 30.0);
#ifdef LOOK_RICH
		vec3 air = lamp_air(world + to_eye * away * 0.35) * ((1.0 - exp(-away * haze)) * 0.10);
#else
		vec3 air = here * min(away * haze, 0.5) * 0.08;
#endif
		EMISSION = lamp_glow(c, light * ((1.0 - metallic) * dim), shine * mix(vec3(1.0), c * 25.0, metallic) * dim + glow + air, OUTPUT_IS_SRGB);
	} else {
		EMISSION = lamp_glow(vec3(0.0), vec3(0.0), glow, OUTPUT_IS_SRGB);
	}
#else
	AO_LIGHT_AFFECT = 0.45;
	EMISSION = glow;
#endif
#ifdef LOOK_COAT
	CLEARCOAT = coat * (1.0 - 0.7 * scratch);
	CLEARCOAT_ROUGHNESS = clamp(0.06 + 0.25 * smear * wear.y, 0.03, 0.5);
#endif
}
