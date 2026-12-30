shader_type spatial;
// Water for the plain places: clear looking down, bright looking along, ripples, and a line of light where it meets the walls.
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(0.45, 0.76, 0.76);
uniform vec3 sky_c = vec3(0.92, 0.96, 0.98);
uniform vec3 to_sun = vec3(0.3, 0.8, 0.4);
uniform float body = 0.42;
uniform float rush = 0.0;                              // how much it's moving
uniform vec4 shore = vec4(0.0);                        // it runs out here: the x where, which way it's wet (1, -1), how ragged, 1 if it does at all, 2 if it's a puddle
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD; float dist = length(to); vec3 v = to / max(dist, 0.001); float s = 1.0 + rush;
	vec2 a = texture(ripples, at.xz * 0.36 + vec2(TIME * 0.013, TIME * 0.010) * s).rg - 0.5, b = texture(ripples, at.zx * 0.23 - vec2(TIME * 0.009, TIME * 0.014) * s).rg - 0.5, c = texture(ripples, at.xz * 1.3 + vec2(-TIME * 0.03, TIME * 0.02) * s).rg - 0.5;
	vec3 n = normalize(vec3((a.x + b.y + c.x * 0.4) * (0.22 + rush * 0.4), 1.0, (a.y + b.x + c.y * 0.4) * (0.22 + rush * 0.4)));
	float nv = abs(dot(v, n)), f = 0.03 + 0.97 * pow(1.0 - nv, 4.0); vec3 r = reflect(v, n); float sun = pow(max(dot(r, normalize(to_sun)), 0.0), 260.0);
	vec3 seen = mix(tint * 0.9, sky_c, clamp(0.35 + r.y * 0.9 + (a.x + b.x) * 0.8, 0.0, 1.0)); float al = f + body * (1.0 - f);
	ALBEDO = to_out(min(airy_to((seen * f + tint * body * (1.0 - f)) / max(al, 0.001) + vec3(1.0, 0.97, 0.9) * sun, to, dist), vec3(1.0))); ALPHA = clamp(al + sun, 0.0, 1.0);
	if (shore.w > 1.5) { float d = 0.5 - length(UV - 0.5) - (texture(grain, at.xz * 0.11).b - 0.30) * 0.35; ALPHA *= smoothstep(0.0, 0.05, d); }
	else if (shore.w > 0.5) { float d = (at.x - shore.x) * shore.y + (texture(grain, at.xz * 0.06).b - 0.45) * shore.z; ALPHA *= smoothstep(0.0, 0.25, d); ALBEDO += to_out(vec3(0.10)) * smoothstep(0.35, 0.10, d); }
}
