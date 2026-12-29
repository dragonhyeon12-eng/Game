#include "res://shaders/common.gdshaderinc"

uniform sampler2D day : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 gain = vec3(1.0);
uniform float rich = 1.0;                              // how strong the colour is
varying vec3 at;
varying float dist;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dist = length((VIEW_MATRIX * vec4(at, 1.0)).xyz);
}

void fragment() {
	
#ifdef HOLE
	vec2 o = at.yz - pipe.yz; if (at.x > pipe.x && at.x < pipe.x + 2.4 && dot(o, o) < pipe.w * pipe.w) { discard; }
#endif
	vec3 c = texture(day, UV).rgb * gain; c = mix(vec3(dot(c, vec3(0.35, 0.55, 0.10))), c, rich);
	float a = texture(grain, at.xz * 0.55).g, b = texture(grain, at.zx * 0.071 + 0.3).g, w = texture(grain, at.xz * 0.013).g;
	c *= 0.76 + (a * 0.42 + b * 0.34) * mix(0.9, 0.55, clamp(dist / 70.0, 0.0, 1.0));
	c = mix(c, c * vec3(1.10, 1.02, 0.72), (w - 0.35) * 0.8);
	ALBEDO = to_out(airy(c, dist));
}
