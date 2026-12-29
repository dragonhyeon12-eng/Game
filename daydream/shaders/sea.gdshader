shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, world_vertex_coords;
#include "res://shaders/common.gdshaderinc"

uniform sampler2D ripples : filter_linear_mipmap_anisotropic, repeat_enable;       // slopes in r, g
uniform vec3 deep = vec3(0.30, 0.44, 0.50);
uniform vec3 far_c = vec3(0.98, 0.80, 0.72);
uniform vec3 deep2 = vec3(0.18, 0.20, 0.36);
uniform vec3 far2 = vec3(0.80, 0.52, 0.60);
uniform vec3 sun = vec3(0.0, 0.3, -1.0);
uniform vec3 sun2 = vec3(0.0, 0.1, -1.0);
uniform vec3 sun_colour = vec3(1.0, 0.82, 0.62);
uniform float scale = 0.16;
varying vec3 at;

void vertex() { at = VERTEX; }

void fragment() {
	vec3 v = at - CAMERA_POSITION_WORLD; float l = length(v); v /= l;
	vec2 a = texture(ripples, at.xz * scale + vec2(TIME * 0.012, TIME * 0.008)).rg - 0.5;
	vec2 b = texture(ripples, at.zx * scale * 0.37 - vec2(TIME * 0.006, TIME * 0.010)).rg - 0.5;
	float calm = clamp(26.0 / l, 0.10, 1.0);
	vec3 n = normalize(vec3((a.x + b.y) * 0.55 * calm, 1.0, (a.y + b.x) * 0.55 * calm));
	float f = 0.05 + 0.95 * pow(1.0 - clamp(dot(-v, n), 0.0, 1.0), 4.0);
	vec3 r = reflect(v, n);
	vec3 s = normalize(mix(sun, sun2, dusk));
	vec3 c = mix(mix(deep, deep2, dusk), mix(far_c, far2, dusk), clamp(f, 0.0, 1.0));
	c += sun_colour * (pow(max(dot(r, s), 0.0), 220.0) * 1.6 + pow(max(dot(r, s), 0.0), 14.0) * 0.22) * (1.0 - dusk * 0.5);
	ALBEDO = to_out(min(airy(c, l), vec3(1.0)));
}
