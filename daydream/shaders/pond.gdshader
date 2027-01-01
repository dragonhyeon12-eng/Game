shader_type spatial;
// Water for the plain places: clear looking down, a mirror looking along, darker where it's deeper, and thin at its edge.
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/around.gdshaderinc"
#include "res://shaders/planar.gdshaderinc"
#include "res://shaders/air.gdshaderinc"
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(0.45, 0.76, 0.76);
uniform vec3 sky_c = vec3(0.92, 0.96, 0.98);
uniform vec3 to_sun = vec3(0.3, 0.8, 0.4);
uniform float body = 0.42;
uniform float mirrored = 0.0;                          // 1: there's a picture of what's round it
uniform float keen = 5.0;                              // how soon it's a mirror, looking along it (5: still, clean water)
uniform float rush = 0.0;                              // how much it's moving
uniform vec4 shore = vec4(0.0);                        // it runs out here: the x where, which way it's wet (1, -1), how ragged, 1 if it does at all, 2 if it's a puddle
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D caustic : filter_linear_mipmap, repeat_enable, hint_default_black;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

// How far in from its edge, in metres: round, not crumbled.
float far_in(vec2 p, vec2 uv) {
	float a = textureLod(grain, p * 0.060, 3.0).b - 0.45, b = textureLod(grain, p * 0.21 + 0.3, 2.0).b - 0.45;
	return shore.w > 1.5 ? (0.46 - length(uv - 0.5)) * 2.6 - (a * 0.9 + b * 0.35) : (p.x - shore.x) * shore.y + a * shore.z + b * 0.7;
}

void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD; float dist = length(to); vec3 v = to / max(dist, 0.001); float s = 1.0 + rush, deep = 1.0, edge = 1.0, rim = 0.0, d = 9.0;
	if (shore.w > 0.5) { d = far_in(at.xz, UV); if (d < -0.30) { discard; } deep = clamp(d * 0.55, 0.0, 1.0); edge = smoothstep(0.0, 0.035, d); rim = smoothstep(0.10, 0.03, d) * edge; }
	vec2 a = texture(ripples, at.xz * 0.36 + vec2(TIME * 0.013, TIME * 0.010) * s).rg - 0.5, b = texture(ripples, at.zx * 0.23 - vec2(TIME * 0.009, TIME * 0.014) * s).rg - 0.5, c = texture(ripples, at.xz * 1.3 + vec2(-TIME * 0.03, TIME * 0.02) * s).rg - 0.5;
	vec2 slow = texture(ripples, at.xz * 0.082 + vec2(TIME * 0.0065, -TIME * 0.0050) * s).rg - 0.5; a += slow * (shore.w > 0.5 ? 0.25 : 0.95);          // (long, slow ones with the small ones riding on them)
	float calm = (0.22 + rush * 0.4) * (shore.w > 0.5 ? 0.18 + 0.22 * deep : 1.0);          // (a skin of water on a floor hardly moves)
	vec3 n = normalize(vec3((a.x + b.y + c.x * 0.4) * calm + rim * 0.5 * shore.y * step(shore.w, 1.5), 1.0, (a.y + b.x + c.y * 0.4) * calm));
	vec2 rings = wake(at.xz); n = normalize(n + vec3(rings.x, 0.0, rings.y) * 0.9);
	float nv = clamp(abs(dot(v, n)), 0.0, 1.0), f = 0.022 + 0.978 * pow(1.0 - nv, keen); vec3 r = reflect(v, n); r.y = abs(r.y); float sun = pow(max(dot(r, normalize(to_sun)), 0.0), 260.0);
	vec3 seen = mix(tint * 0.9, sky_c, clamp(0.35 + r.y * 0.9 + (a.x + b.x) * 0.8, 0.0, 1.0)), here = vec3(1.0);
	if (mirrored > 0.5) { seen = seen_from(at, r, 0.6 + min(dist * 0.03, 1.4)); float br = max(seen.r, max(seen.g, seen.b)); seen *= 1.0 + 0.9 * smoothstep(0.80, 1.0, br); here = seen_from(at, vec3(0.0, 1.0, 0.0), 6.5); sun = 0.0; }
	if (planar > 0.5) { seen = from_under(seen, n, SCREEN_UV, VIEW_MATRIX, 0.0); }
	float some = shore.w > 0.5 ? 1.0 - pow(1.0 - body * (0.25 + 0.75 * deep), 1.0 / max(nv, 0.30)) : body;          // (how much of it you look through)
	vec3 of_it = tint * (mirrored > 0.5 ? here * 0.9 : vec3(1.0)); if (mirrored > 0.5) { of_it *= 0.94 + 0.42 * texture(caustic, at.xz * 0.27 + a * 0.05 + vec2(TIME * 0.011, TIME * 0.008)).r * deep; }
	float al = f + some * (1.0 - f); vec3 col = (seen * f + of_it * some * (1.0 - f)) / max(al, 0.001) + vec3(1.0, 0.97, 0.9) * sun;
	if (wake_at.w > 0.5) {                                                                                  // rings: over a floor you can see, it's how they gather the light and spread it that shows
		float g = dot(rings, vec2(0.79, 0.61)) * 2.2, m = g > 0.0 ? smoothstep(0.12, 1.1, g) * 0.40 : min(-g, 1.0) * 0.17; col = mix(col, g > 0.0 ? min(here * 1.15, vec3(1.0)) * sky_c : col * 0.3, m / max(m + al * (1.0 - m), 0.001)); al += m * (1.0 - al);
	}
	al = clamp(al + sun, 0.0, 1.0); al *= edge;
	if (d < 0.06) { float damp = 0.34 * smoothstep(-0.30, 0.02, d) * (1.0 - edge); col = mix(col, vec3(0.10, 0.10, 0.09), damp / max(damp + al, 0.001)); al = max(al, damp); }          // (the floor's dark just past it)
	ALBEDO = to_out(min(with_beams(airy_to(col, to, dist), CAMERA_POSITION_WORLD, at), vec3(1.0))); ALPHA = al;
}
