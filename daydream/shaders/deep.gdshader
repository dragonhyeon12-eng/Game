shader_type spatial;
// The sea, from inside it: only which way you're looking matters, so it has no walls and no corners. Overhead, the waves from underneath: straight up you see
// out through them, further off they're a mirror with the deep in it, and it all moves.
render_mode unshaded, shadows_disabled, cull_back, world_vertex_coords;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/deep.gdshaderinc"
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
varying vec3 at;
void vertex() { at = VERTEX; }

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD, d = normalize(at - eye), c = water_from(d);
	if (d.y > 0.03) {
		float t = (surface - eye.y) / d.y; vec2 q = eye.xz + d.xz * t;
		q += d.xz / max(d.y, 0.2) * (texture(caustic, q * 0.030 + vec2(TIME * 0.006, TIME * 0.004)).b - 0.5) * 1.5;          // (they've got height: near ones cover what's behind them)
		vec2 a = texture(ripples, q * 0.030 + vec2(TIME * 0.010, TIME * 0.007)).rg - 0.5, b = texture(ripples, q.yx * 0.073 - vec2(TIME * 0.016, TIME * 0.021)).rg - 0.5, e = texture(ripples, q * 0.19 + vec2(-TIME * 0.040, TIME * 0.031)).rg - 0.5;
		vec2 s = a * 1.05 + b.yx * 0.75 + e * 0.38 * smoothstep(60.0, 18.0, t); s *= 0.80; vec3 n = normalize(vec3(s.x, -1.0, s.y)); vec3 up = refract(d, n, 1.24); vec3 seen;
		vec3 back = reflect(d, n); seen = water_from(vec3(back.x, -abs(back.y) * 0.35, back.z)) * 1.16 + vec3(0.02, 0.06, 0.07) + vec3(0.30, 0.46, 0.46) * pow(clamp(0.5 + s.x * 0.9 + s.y * 1.1, 0.0, 1.0), 4.0);
		if (dot(up, up) > 0.01) { float f = 1.0 - smoothstep(0.0, 1.0, up.y); vec3 air = mix(vec3(0.82, 0.97, 1.0), vec3(0.50, 0.84, 0.92), f); float g = max(dot(up, normalize(vec3(0.33, 0.80, 0.49))), 0.0); air += vec3(1.0, 0.98, 0.90) * (pow(g, 90.0) * 0.9 + pow(g, 9.0) * 0.18); seen = mix(air, seen, f * f * f); }
		c = mix(c, min(seen, vec3(1.0)), exp(-pow(t * 0.0175, 1.6)) * smoothstep(0.03, 0.16, d.y));
	}
	c = lit_water(c, shafts(eye, d, 60.0)); c += (hash1(FRAGCOORD.xy) - 0.5) / 150.0; ALBEDO = to_out(clamp(c, vec3(0.0), vec3(1.0)));
}
