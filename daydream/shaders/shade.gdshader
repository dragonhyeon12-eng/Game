shader_type spatial;
// The shade under somebody: where their feet keep the light off the floor, and, if they're standing in the sun, the whole length of them.
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/air.gdshaderinc"
varying vec2 q; varying float sun_; varying float long_; varying float dist;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; float big = length(MODEL_MATRIX[0].xyz); vec3 s = the_sun(); sun_ = opens > 0 ? through(o + vec3(0.0, 0.5, 0.0)) : 0.0; vec2 away = length(s.xz) > 0.01 ? -normalize(s.xz) : vec2(0.0, 1.0); float far = 1.72 / max(s.y / length(s.xz), 0.2);
	q = VERTEX.xz * 2.0; vec2 p; long_ = 0.0;
	if (UV2.x < 0.5) { p = q * (o.y > 0.05 ? 0.26 : 0.46) * big; } else { float t = q.y * 0.5 + 0.5; long_ = t; p = (away * (t * far) + vec2(-away.y, away.x) * q.x * (0.24 + 0.10 * t)) * big; if (sun_ < 0.05 || o.y > 0.05) { p = vec2(0.0); } }          // (not on a stair: it's drawn flat, and would hang in the air)
	vec3 w = o + vec3(p.x, 0.008 + 0.002 * UV2.x, p.y); q = vec2(q.x, UV2.x < 0.5 ? q.y : 9.0); dist = length(w - CAMERA_POSITION_WORLD); VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	float a = q.y < 5.0 ? 0.50 * pow(clamp(1.0 - length(q), 0.0, 1.0), 1.3) : 0.52 * sun_ * smoothstep(1.0, 0.35 + 0.3 * (1.0 - long_), abs(q.x)) * smoothstep(1.0, 0.80, long_) * smoothstep(0.0, 0.05, long_);
	ALBEDO = to_out(vec3(0.07, 0.065, 0.08)); ALPHA = a * exp(-dist * haze.a * 1.5);
}
