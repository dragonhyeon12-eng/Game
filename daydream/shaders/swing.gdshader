shader_type spatial;
// What hangs in the carriage: straps from the rails, cards from the ceiling. Four pendulums are worked out in scripts/places/train.gd, each
// a little longer than the last; everything here hangs like one of them, so they swing together but never quite alike.
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/around.gdshaderinc"
#include "res://shaders/air.gdshaderinc"
uniform vec4 sway[4];                                  // how far it's swung: across, along; and the same a moment ago (the end of it lags)
uniform float card = 0.0;                              // 1: a card, hung by its top edge (it only swings along)
uniform sampler2D prints : filter_linear_mipmap, repeat_disable, hint_default_white;
varying vec3 at; varying vec3 facing; varying vec4 made; varying vec2 which;

void vertex() {
	vec4 s = sway[int(INSTANCE_CUSTOM.x + 0.5)] * INSTANCE_CUSTOM.y; float l = -VERTEX.y; vec2 a = mix(s.xy, s.zw, clamp(l * 2.6, 0.0, 1.0)); if (card > 0.5) { a.x = 0.0; }
	vec3 p = VERTEX; vec3 n = NORMAL; float cx = cos(a.x), sx = sin(a.x), cz = cos(a.y), sz = sin(a.y);
	p = vec3(p.x * cx - p.y * sx, p.x * sx + p.y * cx, p.z); n = vec3(n.x * cx - n.y * sx, n.x * sx + n.y * cx, n.z);
	p = vec3(p.x, p.y * cz + p.z * sz, -p.y * sz + p.z * cz); n = vec3(n.x, n.y * cz + n.z * sz, -n.y * sz + n.z * cz);
	VERTEX = p; NORMAL = n; at = (MODEL_MATRIX * vec4(p, 1.0)).xyz; facing = normalize(MODEL_NORMAL_MATRIX * n); made = COLOR; which = vec2(mod(INSTANCE_CUSTOM.z, 4.0), floor(INSTANCE_CUSTOM.z / 4.0));
}

void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD; float dist = length(to); vec3 v = to / max(dist, 0.001), n = normalize(facing) * (FRONT_FACING ? 1.0 : -1.0), s = the_sun();
	float sheen = made.a; vec3 c = made.rgb;
	if (card > 0.5) { vec2 uv = UV; if (!FRONT_FACING) { uv.x = 1.0 - uv.x; } uv = clamp(uv, 0.004, 0.996); c = made.r > 0.5 ? texture(prints, (floor(which + 0.5) + uv) * vec2(0.25, 0.5)).rgb : vec3(0.42); sheen = 0.12; }
	vec3 all = all_round(n, 7.5); float lit = (fine > 0.5 ? in_sun(at, s) : 0.35) * max(dot(n, s), card * 0.35 * step(dot(n, s), 0.0) * abs(dot(n, s)));          // (light goes through paper)
	c *= mix(vec3(0.80), all * 1.15, 0.6) + beam.rgb * lit * 0.62;
	if (fine > 0.5) {
		float nv = clamp(dot(-v, n), 0.0, 1.0), f = 0.04 + 0.96 * pow(1.0 - nv, 5.0); float metal = step(0.95, sheen);
		c = mix(c, seen_from(at, reflect(v, n), mix(4.5, 2.0, sheen)) * mix(vec3(1.0), vec3(0.95, 0.94, 0.91), metal), clamp(mix(f * sheen * 0.8, 0.72, metal), 0.0, 0.9));
		c += beam.rgb * pow(max(dot(n, normalize(s - v)), 0.0), 90.0) * sheen * 0.7 * step(0.01, lit);
	}
	ALBEDO = to_out(min(with_beams(airy(in_dark(c, at, n), dist), CAMERA_POSITION_WORLD, at), vec3(1.0)));
}
