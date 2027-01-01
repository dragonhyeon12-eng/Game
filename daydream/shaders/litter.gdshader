shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, skip_vertex_transform;
#include "res://shaders/litter.gdshaderinc"
#include "res://shaders/air.gdshaderinc"
uniform sampler2D light : filter_linear, repeat_disable;
uniform sampler2D light2 : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D light3 : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D from_above : filter_linear, repeat_disable;
uniform vec4 shade_at = vec4(0.0);
uniform vec3 shade_out = vec3(1.0);
uniform vec4 on2 = vec4(0.0);
uniform vec4 on3 = vec4(0.0);
uniform vec3 on_c = vec3(1.0, 0.84, 0.60);
uniform vec3 dyes[6];
uniform float dyed = 0.0;
uniform float many = 0.0;
uniform float lit = 0.0;
uniform float bright = 1.0;
uniform float outside = 0.0;
uniform vec3 stone_a = vec3(0.50, 0.48, 0.45);
uniform vec3 stone_b = vec3(0.70, 0.67, 0.61);
uniform vec3 chip = vec3(0.86, 0.85, 0.80);            // bits of whatever the walls are made of
uniform float chips = 0.0;                             // how many of them are that
uniform vec3 leaf_a = vec3(0.47, 0.33, 0.17);
uniform vec3 leaf_b = vec3(0.62, 0.45, 0.20);
uniform vec3 paper = vec3(0.90, 0.88, 0.82);
vec3 to_light(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
vec3 to_screen(vec3 x) { x = max(x, vec3(0.0)); return pow(clamp(x * (1.0 + x / 9.0) / (1.0 + x * 0.55), 0.0, 1.0), vec3(1.0 / 2.2)); }          // (a soft shoulder: bright things go pale, and never clip)
varying vec3 n; varying vec2 uv_; varying flat vec3 fall; varying flat vec3 kind_;          // kind_: how long for its width, paper?, a ticket?

void vertex() {
	vec3 p; float s, turn, sort_; vec2 l; vec4 m1, m2; vec3 v = VERTEX, m = NORMAL; uv_ = UV; fall = vec3(0.0); kind_ = vec3(0.0); at = vec3(0.0); n = vec3(0.0, 1.0, 0.0);
	if (!put_down(INSTANCE_CUSTOM, CAMERA_POSITION_WORLD, PROJECTION_MATRIX, VIEWPORT_SIZE, p, s, turn, l, sort_, m1, m2)) { me = m1; me2 = m2; POSITION = vec4(2.0, 2.0, 2.0, 1.0); }
	else {
		me = m1; me2 = m2;
		if (what == 0) {
			bool bit = me2.y < chips; vec4 d = dice(floor(v * 5.0 + 9.0) + me.w * 31.0); v *= bit ? 0.72 + 0.56 * d.x : 0.84 + 0.30 * d.x; vec3 by = bit ? vec3(1.15 + me2.z * 0.7, 0.26, 0.95) : vec3(1.0 + me2.z * 0.35, 0.55 + me2.w * 0.25, 0.90); v *= by; m = normalize(m / by); v.y += by.y * 0.72; kind_ = vec3(0.0, bit ? 1.0 : 0.0, 0.0);
		} else if (what == 1) {
			bool sheet = me2.y < papers, stub = sheet && me2.z < 0.42; kind_ = vec3(sheet ? (stub ? 0.52 : 0.75 + 0.25 * me2.w) : 0.52 + 0.16 * me2.z, sheet ? 1.0 : 0.0, stub ? 1.0 : 0.0); float big_ = sheet ? (stub ? 0.85 : 1.5 + 1.1 * me2.z) : 1.0;
			vec2 q = v.xz; float h; if (sheet) { vec4 d = dice(vec3(floor(q * 9.0 + 20.0), me.w * 53.0)); h = stub ? q.x * q.x * 0.16 : (d.x - 0.2) * 0.26 + pow(abs(q.x), 2.0) * 0.30 * me2.w; } else { float e = q.x * (0.3 + me2.w) + q.y * (me2.w - 0.5); h = e * e * (0.35 + 0.55 * me2.z) + q.y * q.y * 0.9 * me2.w; }          // (curled up as it dried)
			v = vec3(q.x, h + 0.03, q.y * kind_.x) * big_; m = vec3(0.0, 1.0, 0.0);
		} else { float e = v.x; v.yz *= 0.042 * (1.25 - 0.55 * abs(e)); v.y += 0.03 + 0.05 * me2.y * e * e; v.z += sin(e * (1.5 + 2.0 * me2.z) + me2.w * 6.0) * 0.10 - sin(me2.w * 6.0) * 0.10; }
		float c = cos(turn), o = sin(turn); mat3 r = mat3(vec3(c, 0.0, -o), vec3(0.0, 1.0, 0.0), vec3(o, 0.0, c)); at = p + r * (v * s); n = r * m;
		vec3 up = vec3(0.0, 1.0, 0.0);
		if (lit > 0.5 && l.x >= 0.0) {
			fall = textureLod(light, l, 0.0).rgb; fall = by_street(fall * fall * 4.0, at, up, many);
			if (on2 != vec4(0.0) || on3 != vec4(0.0)) { vec4 a = textureLod(light2, l, 0.0), b = textureLod(light3, l, 0.0); fall += on_c * (1.0 - dyed) * (dot(a * a, on2) + dot(b * b, on3)) * 4.0; if (dyed > 0.5) { a *= a * on2 * 4.0; b *= b * on3 * 4.0; fall += dyes[0] * a.r + dyes[1] * a.g + dyes[2] * a.b + dyes[3] * b.r + dyes[4] * b.g + dyes[5] * b.b; } }
		} else if (shade_at.z > 0.0) { vec2 q = (at.xz - shade_at.xy) * shade_at.zw, e = smoothstep(vec2(0.0), vec2(0.03), min(q, 1.0 - q)); vec3 f = textureLod(from_above, clamp(q, 0.0, 1.0), 0.0).rgb; fall = by_street(mix(shade_out, f * f * 4.0, e.x * e.y), at, up, many); }
		else { fall = by_street(shade_out, at, up, many); }
		fall += ember_lit(at, up) / max(bright, 0.2); fall *= bright; if (outside > 0.5) { vec3 f = clouded(at.xz); fall *= f * f; }
		vec4 e = VIEW_MATRIX * vec4(at, 1.0); VERTEX = e.xyz; POSITION = over_water(PROJECTION_MATRIX, e, at.y, CAMERA_POSITION_WORLD.y);
	}
}

void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD; float dist = length(to); vec3 v = to / max(dist, 0.001), hard = normalize(cross(dFdy(at), dFdx(at))); hard *= dot(hard, v) > 0.0 ? -1.0 : 1.0; vec3 nn = normalize(n), c; float through_ = 0.0, smooth_ = 0.0;
	if (what == 0) {
		bool bit = kind_.y > 0.5; nn = normalize(mix(nn, hard, bit ? 1.0 : 0.30)); c = to_light(bit ? mix(chip * (0.80 + 0.25 * me2.x), chip * vec3(0.52, 0.48, 0.42), step(abs(nn.y), 0.72)) : mix(stone_a, stone_b, me2.x) * (0.75 + 0.4 * me2.w)); c *= 0.72 + 0.28 * clamp(nn.y * 0.5 + 0.9, 0.0, 1.0) * 1.2; smooth_ = bit ? 0.5 * step(0.72, nn.y) : 0.0;
	} else if (what == 1) {
		vec2 q = uv_ * 2.0 - 1.0; float px = max(fwidth(q.x), fwidth(q.y)); nn = hard.y < 0.0 ? -hard : hard; vec4 g = texture(grain, uv_ * 0.11 + me.xy * 7.0);
		if (kind_.y < 0.5) {                            // a leaf: a stalk, a rib, veins, and its edge nibbled
			float x = q.x * 1.06 + 0.04, w = 0.92 * pow(max(1.0 - x * x, 0.0), 0.62) * (1.0 - 0.28 * x) * (0.94 + 0.10 * abs(sin(x * 17.0 + me2.x * 6.0))) - smoothstep(0.55, 0.75, g.r) * 0.25; bool stalk = x < -0.80 && abs(q.y) < 0.055; if (abs(q.y) > w && !stalk) { discard; }
			float rib = smoothstep(0.05 + px, 0.015, abs(q.y)), vein = smoothstep(0.14 + px * 5.0, 0.03, abs(fract((x - abs(q.y) * 0.55) * 4.6) - 0.5)) * clamp(1.5 - px * 9.0, 0.0, 1.0) * 0.55;
			c = to_light(mix(leaf_a, leaf_b, clamp(me2.y * 1.4 - 0.2 + (g.g - 0.5) * 0.9, 0.0, 1.0))) * (0.72 + 0.5 * g.b); c *= mix(1.0, 1.42, max(rib, vein)); c *= 1.0 - 0.45 * smoothstep(0.25, 0.02, w - abs(q.y)) * me2.w; through_ = 0.5;
		} else if (kind_.z > 0.5) {                     // a ticket: a stripe, a number, a hole punched in it
			vec2 e = abs(q); if (max(e.x, e.y) > 0.97 || length((q - vec2(0.72, 0.0)) * vec2(1.0, 0.52)) < 0.10) { discard; } vec3 ink = me2.x < 0.5 ? vec3(0.93, 0.66, 0.16) : vec3(0.48, 0.66, 0.70);
			c = to_light(paper); c = mix(c, to_light(ink), step(0.62, e.y) * 0.9); float text = step(0.5, fract(q.x * 7.0)) * step(0.25, dice(vec3(floor(q.x * 21.0), floor(q.y * 5.0), me.w)).x); c *= 1.0 - 0.72 * text * step(e.y, 0.42) * step(e.x, 0.55) * step(0.35, fract(q.y * 2.5 + 0.25)) * clamp(1.6 - px * 7.0, 0.35, 1.0); c *= 0.75 + 0.35 * g.g;
		} else {                                        // paper: torn down one side, folded, printed on
			float torn = 0.95 - abs(g.r - 0.5) * 0.9 * step(0.0, q.x) - (texture(grain, uv_ * 0.9 + me.zw).b - 0.5) * 0.10; if (abs(q.x) > torn || abs(q.y) > 0.97 - (g.b - 0.45) * 0.25) { discard; }
			c = to_light(paper * mix(vec3(1.0), vec3(0.92, 0.80, 0.58), me2.x * 0.8)); float row = step(0.45, fract(q.y * 8.0)), word = step(0.28, dice(vec3(floor(q.x * 9.0 + floor(q.y * 8.0) * 3.7), floor(q.y * 8.0), me.w)).y); bool pic = me2.w > 0.55 && q.y < -0.15 && q.x < 0.35;
			float seen = clamp(1.6 - px * 11.0, 0.0, 1.0); c *= 1.0 - (pic ? 0.45 + 0.25 * g.b : 0.55 * mix(0.33, row * word, seen)) * step(abs(q.x), 0.80); c *= 0.80 + 0.30 * g.g; through_ = 0.25;
		}
		c *= 0.80 + 0.40 * clamp(dot(nn, normalize(vec3(0.35, 0.85, 0.30))), 0.0, 1.0);
	} else { c = to_light(mix(vec3(0.27, 0.21, 0.155), vec3(0.42, 0.35, 0.27), me2.x)) * (0.70 + 0.4 * max(nn.y, 0.0)); }
	vec3 l = fall * (0.62 + 0.38 * clamp(nn.y, 0.0, 1.0)) + torchlit(at, nn) * mix(0.75, 1.0, through_); c *= l; c += l * smooth_ * 0.05 * pow(1.0 - abs(dot(v, nn)), 4.0);
	ALBEDO = to_out(min(with_beams(airy_to(to_screen(c), to, dist), CAMERA_POSITION_WORLD, at), vec3(1.0)));
}
