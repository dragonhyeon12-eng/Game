shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"

uniform sampler2D day : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D evening : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float two = 0.0;                                                          // is there an evening picture?
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;                    // fine, tiling: plaster, stone, cloth up close
uniform float grain_amount = 0.10;
uniform float grain_scale = 1.4;
uniform float lift = 1.0;                                                         // below 1: brighter shadows
uniform float rich = 1.0;                                                         // below 1: paler
varying vec3 at;
varying vec3 facing;
varying float dist;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; facing = abs(MODEL_NORMAL_MATRIX * NORMAL);
	dist = length((VIEW_MATRIX * vec4(at, 1.0)).xyz);
}

void fragment() {
	vec3 c = texture(day, UV).rgb;
	if (two > 0.0) { c = mix(c, texture(evening, UV).rgb, dusk); }
	c = pow(max(mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, rich), vec3(0.0)), vec3(lift));
	vec2 q = facing.y > 0.7 ? at.xz : (facing.x > facing.z ? at.zy : at.xy);
	float n = texture(grain, q * grain_scale).r - 0.5;
	c *= 1.0 + n * grain_amount * clamp(3.0 / dist, 0.0, 1.0) * 2.0;
	ALBEDO = to_out(airy(c, dist));
}
