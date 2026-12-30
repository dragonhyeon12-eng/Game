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
	vec2 d = texture(ripples, vec2(at.x * 0.8 - at.z * 0.6, at.x * 0.6 + at.z * 0.8) * scale * 2.7 + vec2(TIME * 0.019, -TIME * 0.015)).rg - 0.5;
	vec2 g = texture(ripples, vec2(at.x * 0.6 + at.z * 0.8, at.z * 0.6 - at.x * 0.8) * scale * 0.083 + vec2(TIME * 0.0021, TIME * 0.0013)).rg - 0.5;       // the swell, and patches where the wind's on it
	float calm = clamp(26.0 / l, 0.10, 1.0); vec2 tilt = (a + b.yx + d * 0.45 * clamp(18.0 / l, 0.0, 1.0)) * (0.72 + g.x * 0.5) + g * 0.35;
	vec3 n = normalize(vec3(tilt.x * 0.52 * calm, 1.0, tilt.y * 0.52 * calm));
	// 2% straight down; far off you never see it at less than a slant, because the waves lean, so it never quite turns into a mirror
	float lean = 0.10 * (1.0 - calm); float f = 0.02 + 0.98 * pow(1.0 - clamp(dot(-v, n) + lean, 0.0, 1.0), 5.0) / (1.0 + lean * 2.0);
	vec3 r = reflect(v, n); vec3 s = normalize(mix(sun, sun2, dusk));
	vec3 body = mix(deep, deep2, dusk), low = mix(far_c, far2, dusk); vec3 over = mix(low, mix(body * 1.25 + 0.12, body * 1.15, dusk), smoothstep(0.02, 0.60, r.y));        // the sky it shows: pale low down, deeper overhead
	body *= 0.92 + 0.30 * clamp(tilt.x * s.x + tilt.y * s.z + 0.25, 0.0, 1.0);                                        // light coming through the side of a wave
	vec3 c = mix(body, over, clamp(f * 1.12, 0.0, 1.0));
	c += sun_colour * (pow(max(dot(r, s), 0.0), mix(90.0, 420.0, calm)) * mix(0.9, 2.4, calm) + pow(max(dot(r, s), 0.0), 14.0) * 0.20) * (1.0 - dusk * 0.5);
	ALBEDO = to_out(min(airy(c, l), vec3(1.0)));
}
