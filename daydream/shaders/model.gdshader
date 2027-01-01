shader_type spatial;
// Real models (tools/bake/shelf.py): each has its own place in its group's pictures. How much light falls on each of its points was worked out where
// it stands (tools/bake/stand.py). COLOR: that light, the square root of it over 4. UV2: which way it comes from, and what colour this one's painted.
render_mode unshaded, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/stuff.gdshaderinc"
#include "res://shaders/around.gdshaderinc"
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/under.gdshaderinc"
uniform sampler2D coat : filter_linear_mipmap_anisotropic, repeat_disable;          // colour; how much of a metal (1: none, 0.5: all)
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_disable;        // which way it slopes; how rough; how open
uniform vec4 on2 = vec4(0.0);                          // lamps that can be put on, and how much each is
uniform vec4 on3 = vec4(0.0);
uniform float trains = 0.0;                            // the third of its lamps is a train going by
uniform vec3 on_c = vec3(1.0, 0.84, 0.60);
uniform vec3 dyes[6];
uniform float dyed = 0.0;
uniform float two = 0.0;                               // is there an evening? (Then CUSTOM0 is its light.)
uniform float many = 0.0;                              // there are a lot of this one (by_street)
uniform float lit = 0.0;                               // (0: nobody's worked its light out)
uniform float shine = 1.0;
uniform float bright = 1.0;
uniform vec3 shaft = vec3(0.0);
uniform vec3 to_key = vec3(0.45, 0.80, 0.40);
uniform vec3 key = vec3(0.42, 0.40, 0.34);
uniform vec3 above = vec3(0.66, 0.69, 0.74);
uniform vec3 below = vec3(0.46, 0.44, 0.42);
uniform float outside = 0.0;
uniform float moss = 0.0;
uniform float moss_from = 0.0;
uniform int lamps = 0;
uniform vec4 lamp_at[8];
uniform vec4 lamp_c[8];
varying vec3 at; varying vec3 n; varying vec4 a2; varying vec4 a3; varying vec3 dye;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize(MODEL_NORMAL_MATRIX * NORMAL); vec4 hi = floor(CUSTOM0 / 256.0), lo = CUSTOM0 - hi * 256.0; a2 = vec4(lo.x, hi.x, lo.y, 0.0) / 255.0; if (trains > 0.5) { a2.b *= sqrt(by_train(at)); } a3 = vec4(hi.y, lo.z, hi.z, 0.0) / 255.0;          // (three and three, as in the pictures)

	vec2 h = floor(UV2 * 0.5); UV2 = UV2 - h * 2.0; dye = lit > 0.5 ? vec3(mod(h.x, 64.0), floor(h.x / 64.0), h.y) / 48.0 : vec3(1.0); POSITION = over_water(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), at.y, CAMERA_POSITION_WORLD.y);
}

void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD; float dist = length(to); vec3 v = to / max(dist, 0.001); vec3 nn = normalize(n); vec4 a = texture(coat, UV), r = texture(relief, UV);
	vec2 g = abs(nn.y) > 0.6 ? at.xz : abs(nn.x) > 0.6 ? at.zy : at.xy; vec4 far = texture(grain, g * 0.037 + 0.2), mid = texture(grain, g * 0.23);
	float metal = clamp(2.0 - a.a * 2.0, 0.0, 1.0), rough = r.b, open = clamp((r.a - 0.25) / 0.75, 0.0, 1.0); vec2 slope = (r.rg - 0.5) * 2.4; vec3 paint = to_light(a.rgb * mix(dye, vec3(1.0), metal * 0.8)); vec3 base = paint * (0.90 + 0.22 * far.g);          // (and no two quite alike)
	if (fine > 0.5 && dist < 3.5) { vec4 near = texture(grain, g * 2.9), close = texture(grain, g.yx * 11.3); float k = smoothstep(3.5, 0.8, dist); base *= 1.0 + ((near.g - 0.5) * 0.13 + (close.r - 0.5) * 0.12) * k; rough = clamp(rough + (near.b - 0.5) * 0.16 * k, 0.03, 1.0); slope += (close.rg - 0.5) * 0.10 * k * rough; }
	if (age > 0.0) { float grime = smoothstep(0.42, 0.75, far.b * 0.6 + mid.g * 0.4) * age; base *= 1.0 - grime * 0.16 * (0.6 + (1.0 - open) * 1.6); }
	if (moss > 0.0) {
		float h = max(at.y - moss_from, 0.0) / moss; float k = far.b * 0.55 + far.g * 0.35 + mid.b * 0.30 + (1.0 - open) * 0.35 + (nn.y > 0.6 ? 0.10 : 0.0); k = smoothstep(0.0, 0.17, k - 0.50 - h * h * 0.75 - h * 0.18);
		if (k > 0.01) { Made q = loose(16, g, mid.r); k = clamp(k * 1.7 - (1.0 - q.open) * 0.45 * (1.0 - k), 0.0, 1.0); vec3 green = to_light(mix(vec3(0.34, 0.44, 0.15), vec3(0.62, 0.68, 0.27), mid.g * 0.7 + far.r * 0.4)); base = mix(base, green * to_light(q.c * 0.5) / 0.2176, k); paint = mix(paint, green, k); metal *= 1.0 - k; rough = mix(rough, q.rough, k); open = mix(open, q.open, k); slope = mix(slope, vec2(0.0), k); }
	}
	// the light
	vec3 fall; vec2 side;
	if (lit > 0.5) { fall = by_street(COLOR.rgb * COLOR.rgb * 4.0, at, nn, many); side = (clamp((UV2 * 64.0 - 2.0) / 60.0, 0.0, 1.0) - 0.5) * 2.4; if (two > 0.5) { fall = mix(fall, a2.rgb * a2.rgb * 4.0, dusk); } else { fall += on_c * (1.0 - dyed) * (dot(a2 * a2, on2) + dot(a3 * a3, on3)) * 4.0; if (dyed > 0.5) { vec4 p = a2 * a2 * on2 * 4.0, q = a3 * a3 * on3 * 4.0; fall += dyes[0] * p.r + dyes[1] * p.g + dyes[2] * p.b + dyes[3] * q.r + dyes[4] * q.g + dyes[5] * q.b; } } }
	else {
		fall = to_light(mix(below, above, nn.y * 0.5 + 0.5) + key * max(dot(nn, normalize(to_key)), 0.0)) * 1.12; side = vec2(0.25, 0.35);
		for (int i = 0; i < lamps; i++) { vec3 o = lamp_at[i].xyz - at; float l = length(o), q = clamp(1.0 - l / lamp_at[i].w, 0.0, 1.0); fall += lamp_c[i].rgb * lamp_c[i].a * q * q * (0.45 + 0.55 * max(dot(nn, o / max(l, 0.01)), 0.0)); }
	}
	if (shaft.r > 0.0) { fall += shaft * through(at) * max(dot(nn, the_sun()), 0.0); }
	fall *= bright * (1.0 - torch_way.w) * (1.0 - torch_way.w) * (1.0 - torch_way.w); if (outside > 0.5) { vec3 c = clouded(at.xz); fall *= c * c; }
	fall += ember_lit(at, nn);
	vec3 lamp = vec3(0.0), nt = nn;
	if (torch.w > 0.0) {                                    // the lamp in your hand
		vec2 uv = vec2(UV.x, -UV.y); vec3 px = dFdx(at), py = dFdy(at); vec2 ux = dFdx(uv), uy = dFdy(uv); vec3 T = px * uy.y - py * ux.y, B = py * ux.x - px * uy.x; float s = max(dot(T, T), dot(B, B)); if (s > 0.0) { s = 1.0 / sqrt(s); nt = normalize(nn + (T * slope.x + B * slope.y) * s * sign(ux.x * uy.y - uy.x * ux.y) * 0.8); }
		lamp = torchlit(at, nt) * mix(1.0, open, 0.8);
	}
	float edge = clamp(2.4 - dist * 0.10, 0.25, 1.0); slope *= edge; vec3 c = base * (fall * max(1.0 + dot(slope, side), 0.12) * mix(1.0, open, edge * 0.9) + lamp) * (1.0 - 0.80 * metal);
	if (shine > 0.0 && rough < 0.86) {
		vec2 uv = vec2(UV.x, -UV.y); vec3 px = dFdx(at), py = dFdy(at); vec2 ux = dFdx(uv), uy = dFdy(uv); vec3 T = px * uy.y - py * ux.y, B = py * ux.x - px * uy.x; float s = max(dot(T, T), dot(B, B)); vec3 nb = nn;
		if (s > 0.0 && fine > 0.5) { s = 1.0 / sqrt(s); float flip = sign(ux.x * uy.y - uy.x * ux.y); nb = normalize(nn + (T * slope.x + B * slope.y) * s * flip * 0.8); }
		float nv = clamp(dot(-v, nb), 0.02, 1.0); vec3 f0 = mix(vec3(0.045), clamp(paint, 0.0, 1.0), metal); float gloss = 1.0 - rough; vec3 f = f0 + (max(vec3(gloss), f0) - f0) * pow(1.0 - nv, 5.0);
		vec3 d = reflect(v, nb); vec3 turns = fwidth(d); float thin = log2(max((turns.x + turns.y + turns.z) * 90.0, 1.0)); vec3 seen = seen_from(at, d, max(rough * 7.0, thin)); float b = max(seen.r, max(seen.g, seen.b)); seen = to_light(seen) * (1.0 + 5.0 * smoothstep(0.86, 1.0, b) * gloss);
		vec3 past = max(max(room_min - at, at - room_max), vec3(0.0)); seen = mix(seen, min(to_light(haze.rgb), fall * 0.8), smoothstep(0.05, 0.6, max(past.x, max(past.y, past.z))) * (1.0 - 0.55 * metal));
		float l = dot(fall, vec3(0.3, 0.59, 0.11)); c += seen * f * smoothstep(0.0, 0.30, l + 0.02) * mix(1.0, open, 0.7) * smoothstep(0.86, 0.55, rough) * shine;
	}
	if (streets > 0.5 && rough < 0.5) { c += SODIUM * street_glint(at, nn, min(2.0 / max(rough * rough * rough * rough, 0.002), 420.0), CAMERA_POSITION_WORLD) * (1.0 - rough) * 0.12; }
	if (torch.w > 0.0 && rough < 0.9) { float e = 2.0 / max(rough * rough * rough * rough, 0.0006); c += mix(TORCH, TORCH * paint * 1.6, metal) * torch_glint(at, nt, min(e, 900.0), CAMERA_POSITION_WORLD) * (1.0 - rough) * mix(0.16, 0.9, metal) * open; }
	c = to_screen(c); if (rich < 1.0 || lift < 1.0) { c = pow(max(mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, rich), vec3(0.0)), vec3(lift)); }
	c = watery(c, at, nn, v, dist, CAMERA_POSITION_WORLD);
	ALBEDO = to_out(min(with_beams(airy_to(c, to, dist), CAMERA_POSITION_WORLD, at), vec3(1.0)));
}
