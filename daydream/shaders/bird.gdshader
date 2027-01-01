shader_type spatial;
// Birds (tools/bake/shelf_birds.py, put together in scripts/fowl.gd). Every part of one is in the one mesh, and the wings are worked out here, so a whole
// flock is one thing to draw. UV2.x: 0 the body, 1 the near half of a wing, 2 the far half (negative: the left one); UV2.y: how much it's its head.
render_mode unshaded, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/stuff.gdshaderinc"
uniform sampler2D coat : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 to_key = vec3(0.45, 0.80, 0.40);
uniform vec3 key = vec3(0.30, 0.29, 0.25);
uniform vec3 above = vec3(0.66, 0.69, 0.74);
uniform vec3 below = vec3(0.46, 0.44, 0.42);
uniform vec3 shoulder = vec3(0.040, 0.020, -0.045);    // where the right wing goes on,
uniform vec3 wrist = vec3(0.245, 0.020, -0.075);       // and where it bends
uniform vec3 neck = vec3(0.0, 0.190, -0.09);
uniform float beat = 0.0;                              // how far through its wingbeats it is
uniform float flap = 1.0;                              // how hard it's beating them (0: gliding)
uniform float fold = 0.0;                              // 1: put away
uniform float idle = 0.0;                              // 1: one of many, a long way up: mostly gliding, now and then a few beats
uniform float nosy = 1.0;                              // how much they look about
varying vec3 at; varying vec3 n; varying float seed;

vec3 spin(vec3 p, int a, float r) { float c = cos(r), s = sin(r); if (a == 1) { return vec3(p.x * c + p.z * s, p.y, p.z * c - p.x * s); } return vec3(p.x * c - p.y * s, p.x * s + p.y * c, p.z); }
float chance(float i) { return fract(sin(i * 91.7 + 3.1) * 43758.5); }

void vertex() {
	float who = INSTANCE_CUSTOM.x; seed = who; float part = abs(UV2.x), s = UV2.x < 0.0 ? -1.0 : 1.0; vec3 p = VERTEX, m = NORMAL;
	if (UV2.y > 0.0) {                                   // it looks one way, and then it looks another
		float t = TIME * (0.55 + 0.35 * who) + who * 37.0, i = floor(t), f = smoothstep(0.0, 0.09, fract(t)), a = (mix(chance(i + who * 9.0), chance(i + 1.0 + who * 9.0), f) - 0.5) * 2.1 * nosy; a *= UV2.y; p = spin(p - neck, 1, a) + neck; m = spin(m, 1, a);
	}
	float b = beat * (0.9 + 0.2 * who) + who * 40.0, k = flap; if (idle > 0.5) { k = 0.06 + 0.60 * smoothstep(0.55, 0.85, sin(beat * 0.045 + who * 60.0)); }
	float w = sin(b), up = max(cos(b), 0.0) * k;         // (on the way up they're half folded)
	if (part > 0.5) {
		p.x *= s; m.x *= s; float a1 = 0.16 + w * 0.62 * k - 0.10 * k, a2 = -0.14 + sin(b - 1.05) * 0.50 * k - 0.10 * (1.0 - k), f1 = 0.10 + 0.22 * up, f2 = -0.16 - 0.48 * up;
		a1 = mix(a1, 0.95, fold); a2 = mix(a2, -0.25, fold); f1 = mix(f1, 0.95, fold); f2 = mix(f2, -2.15, fold);
		if (part > 1.5) { p = spin(spin(p - wrist, 1, f2), 2, a2) + wrist; m = spin(spin(m, 1, f2), 2, a2); }
		p = spin(spin(p - shoulder, 1, f1), 2, a1) + shoulder; m = spin(spin(m, 1, f1), 2, a1); p.x *= s; m.x *= s;
	}
	p.y -= w * k * 0.10 * shoulder.x / 0.040 * 0.25;
	VERTEX = p; NORMAL = m; at = (MODEL_MATRIX * vec4(p, 1.0)).xyz; n = normalize(MODEL_NORMAL_MATRIX * m);
}

void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD; float dist = length(to); vec3 v = to / max(dist, 0.001), nn = normalize(n); vec4 a = texture(coat, UV), r = texture(relief, UV); float open = clamp((r.a - 0.25) / 0.75, 0.0, 1.0); vec2 slope = (r.rg - 0.5) * 2.4; vec3 base = to_light(a.rgb) * mix(0.90, 1.0, seed);
	vec2 uv = vec2(UV.x, -UV.y); vec3 px = dFdx(at), py = dFdy(at); vec2 ux = dFdx(uv), uy = dFdy(uv); vec3 T = px * uy.y - py * ux.y, B = py * ux.x - px * uy.x; float s = max(dot(T, T), dot(B, B)); vec3 nt = nn;
	if (s > 0.0) { s = 1.0 / sqrt(s); nt = normalize(nn + (T * slope.x + B * slope.y) * s * sign(ux.x * uy.y - uy.x * ux.y)); }
	float k = 1.0 - torch_way.w; k = k * k * k; vec3 kd = normalize(to_key); float d = dot(nt, kd);
	vec3 round_ = to_light(mix(below, above, nt.y * 0.5 + 0.5)), sun = to_light(key) * 2.2; vec3 fall = (round_ * mix(1.0, open, 0.8) + sun * (smoothstep(-0.2, 1.0, d) * mix(1.0, open, 0.5) + 0.30 * smoothstep(0.1, 1.0, -d))) * k;
	if (streets > 0.5) { fall += night_sky(nt) + SODIUM * street_near(at, nt).x; }
	fall += (ember_lit(at, nt) + torchlit(at, nt)) * mix(1.0, open, 0.7);
	float nv = clamp(dot(-v, nt), 0.02, 1.0), e = 2.0 / max(r.b * r.b * r.b * r.b, 0.002); vec3 h = normalize(kd - v); vec3 c = base * fall + sun * k * 0.04 * pow(max(dot(nt, h), 0.0), e) * (e + 2.0) * 0.10 * open + torch_glint(at, nt, 40.0, CAMERA_POSITION_WORLD) * 0.05 * (1.0 - r.b) + round_ * k * pow(1.0 - nv, 5.0) * (1.0 - r.b) * 0.5 * open;
	ALBEDO = to_out(min(airy_to(to_screen(c) * clouded(at.xz), to, dist), vec3(1.0)));
}
