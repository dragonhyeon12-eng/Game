shader_type spatial;
// Glass: what's behind it shows through, what's round it shows in it, and hands have been on it.
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/around.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float shine = 1.0;
uniform float age = 0.5;
varying vec3 at; varying vec3 n;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize(MODEL_NORMAL_MATRIX * NORMAL); POSITION = over_water(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), at.y, CAMERA_POSITION_WORLD.y); }
void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD; float dist = length(to); vec3 v = to / max(dist, 0.001); vec3 nn = normalize(n); nn *= dot(nn, v) > 0.0 ? -1.0 : 1.0; float nv = clamp(dot(-v, nn), 0.0, 1.0); vec2 g = abs(nn.y) > 0.6 ? at.xz : abs(nn.x) > 0.6 ? at.zy : at.xy;
	vec4 a = texture(grain, g * 0.35), b = texture(grain, vec2(g.x * 2.1, g.y * 0.16)); float dust = smoothstep(0.40, 0.85, a.g * 0.6 + b.g * 0.4) * age, hand = smoothstep(0.66, 0.78, texture(grain, g * 1.3 + 0.4).b) * smoothstep(0.6, 0.9, a.b + 0.2) * age;
	vec3 seen = shine > 0.0 ? seen_from(at, reflect(v, nn), hand * 3.0) : mix(haze.rgb, vec3(1.0), 0.4); float br = max(seen.r, max(seen.g, seen.b)); seen *= 1.0 + 0.6 * smoothstep(0.86, 1.0, br); float f = 0.05 + 0.95 * pow(1.0 - nv, 5.0);
	vec3 veil = COLOR.rgb * vec3(0.93, 0.97, 0.96); float body = 0.07 + dust * 0.16 + hand * 0.07 + 0.10 * (1.0 - nv); float all = 1.0 - (1.0 - body) * (1.0 - f); vec3 c = mix(veil * 0.86, seen, f / max(all, 0.001));
	if (torch.w > 0.0 || torch_way.w > 0.0) { c = in_dark(c, at, nn); float gl = torch_glint(at, nn, 700.0, CAMERA_POSITION_WORLD); c += TORCH * gl * 0.5; all = max(all, min(gl, 1.0)); }
	ALBEDO = to_out(min(airy_to(c, to, dist), vec3(1.0))); ALPHA = clamp(all, 0.0, 1.0);
}
