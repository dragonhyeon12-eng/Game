shader_type spatial;
// The coats in the department store, after closing: each on its hanger, going round on a rail (scripts/places/closing.gd, _loop). They swing, and they part for you.
// UV: what it's made of (0 cloth, 1 lining, 2 buttons, 3 the hanger, 4 its hook), how much light gets to it. INSTANCE_CUSTOM: how far along it is, what colour, which rail, how it swings.
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/stuff.gdshaderinc"
uniform float run = 0.0;
uniform vec3 you = vec3(0.0, -99.0, 0.0);
uniform float half_ = 12.6;
uniform float round_ = 1.15;
uniform vec3 all_round = vec3(0.016, 0.022, 0.022);
varying vec3 tint; varying vec3 n; varying vec3 at; varying vec3 was; varying vec3 what_; varying flat float self; varying float dist;

float r_(float a, float b) { return fract(sin(a * 91.17 + b * 37.7) * 4375.85); }

void vertex() {
	self = INSTANCE_CUSTOM.y; float me = INSTANCE_CUSTOM.y, z = INSTANCE_CUSTOM.z; float straight = half_ * 2.0, bow = 3.14159265 * round_, full = 2.0 * (straight + bow), s = mod(INSTANCE_CUSTOM.x + run, full); vec3 o, d;
	if (s < straight) { o = vec3(-half_ + s, 0.0, z + round_); d = vec3(1.0, 0.0, 0.0); }
	else if (s < straight + bow) { float a = (s - straight) / round_; o = vec3(half_ + sin(a) * round_, 0.0, z + cos(a) * round_); d = vec3(cos(a), 0.0, -sin(a)); }
	else if (s < 2.0 * straight + bow) { o = vec3(half_ - (s - straight - bow), 0.0, z - round_); d = vec3(-1.0, 0.0, 0.0); }
	else { float a = (s - 2.0 * straight - bow) / round_; o = vec3(-half_ - sin(a) * round_, 0.0, z - cos(a) * round_); d = vec3(-cos(a), 0.0, sin(a)); }
	vec3 p = VERTEX, q = NORMAL; was = p; float size = 0.92 + 0.16 * r_(me, 3.0); p *= vec3(1.0, size, 1.0);
	vec3 side = vec3(d.z, 0.0, -d.x); float hang = clamp(-p.y / 1.2, 0.0, 1.0); hang *= hang; float t = TIME * (1.1 + 0.5 * me) + me * 40.0; float turn = 0.22 * (r_(me, 5.0) - 0.5) + 0.05 * sin(t * 0.7); float c = cos(turn), sn = sin(turn); vec3 dd = d * c + side * sn, ss = side * c - d * sn;
	vec3 w = o + dd * p.x + ss * p.z + vec3(0.0, p.y, 0.0); vec3 nn = dd * q.x + ss * q.z + vec3(0.0, q.y, 0.0);
	w += (side * sin(t) * 0.045 + d * (sin(t * 0.8) * 0.05 - 0.05)) * hang;
	vec3 at0 = MODEL_MATRIX[3].xyz + o; vec2 away = at0.xz - you.xz; float near = length(away); float near_y = step(abs(you.y - at0.y + 2.0), 1.6);          // (somebody going through)
	float push = near_y * smoothstep(0.95, 0.15, near); vec2 to = near > 0.01 ? away / near : vec2(1.0, 0.0); w.xz += to * push * (0.42 * smoothstep(0.0, 0.75, -p.y) + 0.10); w.y += push * hang * 0.10;
	vec3 cols[8] = vec3[](vec3(0.30, 0.27, 0.25), vec3(0.42, 0.33, 0.24), vec3(0.20, 0.22, 0.28), vec3(0.36, 0.17, 0.16), vec3(0.45, 0.43, 0.40), vec3(0.22, 0.26, 0.22), vec3(0.52, 0.45, 0.34), vec3(0.14, 0.13, 0.14));
	int part = int(UV.x + 0.5); vec3 k = cols[int(r_(me, 1.0) * 7.99)] * (0.85 + 0.3 * r_(me, 2.0)); tint = part == 0 ? k : part == 1 ? k * 0.55 + vec3(0.05) : part == 2 ? vec3(0.16, 0.13, 0.11) : part == 3 ? vec3(0.44, 0.31, 0.20) : vec3(0.55);
	VERTEX = w; NORMAL = nn; n = normalize(nn); at = (MODEL_MATRIX * vec4(w, 1.0)).xyz; dist = length(at - CAMERA_POSITION_WORLD); what_ = vec3(float(part), UV.y, me);
}

void fragment() {
	int part = int(what_.x + 0.5); vec3 m = normalize(n), eye = CAMERA_POSITION_WORLD, v = normalize(at - eye); if (dot(m, v) > 0.0) { m = -m; } float ao = what_.y, me = self; vec3 c = pow(tint, vec3(2.2)); float open = 1.0, close = clamp(1.6 - dist * 0.25, 0.0, 1.0);
	vec4 g = texture(grain, vec2(was.x + was.z * 0.7, was.y) * 1.1 + me);
	if (part < 2) {
		float kind = r_(me, 9.0); if (part == 0 && kind < 0.16) { c *= 1.0 + 0.9 * smoothstep(0.44, 0.47, abs(fract((was.z + was.x) / 0.05) - 0.5)); } else if (part == 0 && kind < 0.32) { vec2 q = abs(fract(vec2(was.z + was.x, was.y) / 0.11) - 0.5); c *= 1.0 - 0.45 * max(smoothstep(0.30, 0.34, q.x), smoothstep(0.30, 0.34, q.y)); }
		if (close > 0.0 && fine > 0.5) { Made o = layer(18, vec2(was.z + was.x, was.y)); c *= mix(vec3(1.0), o.c, close); open = mix(1.0, o.open, close * 0.8); }
		c *= 0.60 + 0.55 * g.g; c = mix(c, vec3(0.20, 0.19, 0.17), smoothstep(-0.22, 0.0, was.y) * smoothstep(0.1, 0.8, m.y) * (0.3 + 0.7 * g.r) * 0.6);          // (dust, on the shoulders)
	}
	float nv = clamp(dot(-v, m), 0.0, 1.0); vec2 s = street(at, m); vec3 tl = torchlit(at, m); vec3 light = all_round * (0.55 + 0.45 * m.y) * (1.0 - torch_way.w) + SODIUM * s.x * 0.9 + tl; vec3 o = c * light * (0.25 + 0.75 * ao) * ao * open;
	if (part >= 2) { o += TORCH * torch_glint(at, m, 40.0, eye) * 0.05 * ao; } else { o += c * tl * pow(1.0 - nv, 3.0) * 0.5; }
	ALBEDO = to_out(min(airy_to(pow(max(o, vec3(0.0)), vec3(0.4545)), at - eye, dist), vec3(1.0)));
}
