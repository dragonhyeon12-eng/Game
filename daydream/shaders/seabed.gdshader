shader_type spatial;
// The bottom of the sea: sand the waves have combed, and rock that was reef. The light on it is baked (reef_light.png); the net of light goes over it.
render_mode unshaded, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/deep.gdshaderinc"
uniform sampler2D light : filter_linear_mipmap, repeat_disable;
uniform sampler2D sand : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 at; varying vec3 n;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = NORMAL; }

void fragment() {
	vec3 far_ = texture(grain, at.xz * 0.021).rgb; vec3 m = normalize(n); float l = texture(light, UV).r;
	vec4 s = texture(sand, at.xz * 0.25), s2 = texture(sand, vec2(at.x * 0.6 - at.z * 0.8, at.x * 0.8 + at.z * 0.6) * 0.083 + 0.4); vec4 r = texture(rock, at.xz * 0.36 + at.y * 0.21);
	float how = smoothstep(0.42, 0.60, (1.0 - m.y) * 2.2 + (far_.b - 0.5) * 1.1 + (r.b - 0.5) * 0.7 + 0.26);          // rock where it's steep, sand where sand would lie
	vec3 cs = vec3(0.86, 0.82, 0.70) * (0.62 + s.b * 0.62) * (0.84 + 0.32 * s2.b) + vec3(0.10, 0.09, 0.07) * s.a; vec3 cr = mix(vec3(0.44, 0.46, 0.40), mix(vec3(0.62, 0.42, 0.50), vec3(0.42, 0.52, 0.34), smoothstep(0.35, 0.65, far_.r)), smoothstep(0.42, 0.74, r.a) * 0.75) * (0.35 + r.b * 1.12);
	vec2 slope = mix((0.5 - s.rg) * 0.9 + (0.5 - s2.rg) * 0.4, (0.5 - r.rg) * 1.5, how); vec3 k = normalize(m + vec3(slope.x, 0.0, slope.y)); vec3 c = mix(cs, cr, how);
	c *= mix(vec3(0.56, 0.74, 0.84), vec3(1.06, 1.10, 1.06), smoothstep(0.20, 0.95, l)) * (0.42 + 0.78 * max(dot(k, SUNWARD), 0.0)); c *= 1.0 + net(at) * 1.15 * smoothstep(0.35, 0.85, l) * max(dot(k, SUNWARD), 0.0);
	ALBEDO = to_out(clamp(through_water(c, CAMERA_POSITION_WORLD, at), vec3(0.0), vec3(1.0)));
}
