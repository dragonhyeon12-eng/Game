shader_type spatial;
// The marble head (tools/bake/colossus.py). Its pictures say what colour it is, which way each bit of it faces, and how much of the ceiling
// and of the dark gets to it; the lamps up there and the one in your hand are added here.
render_mode unshaded, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/stuff.gdshaderinc"
uniform sampler2D coat : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bent : filter_linear_mipmap, repeat_disable;
uniform sampler2D fell : filter_linear_mipmap, repeat_disable;
uniform float plain = 0.0;                             // an eye, or a lid: it has no pictures
uniform vec3 now = vec3(0.9, 1.0, 1.08);               // the ceiling
uniform vec3 dim = vec3(0.05, 0.06, 0.07);             // what there is all round
uniform float water = -100.0;                          // where that stands
uniform float wet = -100.0;                            // and stood until a moment ago
uniform vec3 deep_ = vec3(0.05, 0.14, 0.14);
uniform float inside = 0.0;                            // the light in its mouth
uniform vec3 mouth = vec3(0.0);
varying vec3 at; varying vec3 n; varying vec3 own;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = MODEL_NORMAL_MATRIX * NORMAL; own = VERTEX; POSITION = over_water(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), at.y, CAMERA_POSITION_WORLD.y); }
void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD; float dist = length(to); vec3 v = to / max(dist, 0.001); vec3 base, m, l;
	if (plain > 0.5) { base = to_light(vec3(0.80, 0.785, 0.75)) * mix(0.05, 1.0, COLOR.r); m = normalize(n); l = vec3(0.13 + 0.10 * max(m.y, 0.0), 0.52, 1.0); }
	else { base = to_light(texture(coat, UV).rgb); m = normalize(MODEL_NORMAL_MATRIX * (texture(bent, UV).rgb * 2.0 - 1.0)); l = texture(fell, UV).rgb; }
	base = max(base - 0.030, 0.0) * 1.06 + base * base * 0.10;                                                             // (deeper in the dirt)
	vec2 g = abs(m.y) > 0.6 ? at.xz : abs(m.x) > 0.6 ? at.zy : at.xy; vec4 q = texture(grain, g * 0.31), k = texture(grain, g * 1.9); float near = smoothstep(16.0, 3.0, dist);
	Made o = layer(19, g * 1.6); base *= mix(vec3(1.0), to_light(o.c * 0.5) / 0.2176, 0.45 * near) * (0.90 + 0.20 * q.g); m = normalize(m + (vec3(k.r, k.g, k.b) - 0.5) * 0.16 * near);
	float damp = smoothstep(wet + 0.25 + (q.b - 0.5) * 0.9, wet - 0.20, at.y); base *= 1.0 - 0.42 * damp; float rough = mix(0.55, 0.20, damp);
	vec3 fall = now * (l.r * l.r * 9.0 + 0.10 * max(m.y, 0.0) * l.g) + dim * l.g * (0.6 + 0.4 * m.y) + torchlit(at, m) * mix(0.35, 1.0, l.g) * mix(0.6, 1.0, l.b);
	if (inside > 0.0) { vec3 e = mouth - at; float d = length(e); fall += vec3(1.0, 0.72, 0.30) * inside * (0.25 + 0.75 * max(dot(m, e / d), 0.0)) / (0.6 + d * d * 0.5); }
	vec3 c = base * fall; float nv = clamp(-dot(v, m), 0.0, 1.0); c += (now * 0.10 + dim) * pow(1.0 - nv, 5.0) * (1.0 - rough) * l.g; float e = 2.0 / (rough * rough * rough * rough + 0.002); c += TORCH * torch_glint(at, m, min(e, 260.0), CAMERA_POSITION_WORLD) * (1.0 - rough) * 0.16 * l.b;
	if (at.y < water) { float d = water - at.y; c = mix(deep_ * (now * 0.10 + torchlit(at, vec3(0.0, 1.0, 0.0)) * 0.12), c * vec3(0.55, 0.88, 0.85), exp(-d * 0.55)); }
	ALBEDO = to_out(min(airy_to(to_screen(c), to, dist), vec3(1.0)));
}
