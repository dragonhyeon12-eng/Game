#include "res://shaders/common.gdshaderinc"

uniform sampler2D day : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 gain = vec3(1.0);
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform sampler2D meadow : filter_linear_mipmap_anisotropic, repeat_enable;          // real grass from above, 2 m of it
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
	vec3 to = at - CAMERA_POSITION_WORLD;
	vec2 turned = vec2(at.x * 0.8 - at.z * 0.6, at.x * 0.6 + at.z * 0.8); vec3 blades = texture(meadow, at.xz * 0.5).rgb * 2.0; if (fine > 0.5) { blades = mix(blades, texture(meadow, turned * 0.19).rgb * 2.0, 0.42); }          // (two sizes, turned: it never lines up)
	c *= mix(vec3(1.0), blades, mix(0.95, 0.55, clamp(dist / 60.0, 0.0, 1.0)));
	if (fine > 0.5) {
		vec2 s = sunny.xz / max(length(sunny.xz), 0.1);
		// tussocks and hollows, lit from the sun's side
		vec2 n = (texture(relief, at.xz * 0.115).xy - 0.5) * 0.9 + (texture(relief, at.zx * 0.031 + 0.4).yx - 0.5) * 0.8 + (texture(relief, at.xz * 0.42).xy - 0.5) * 0.5 * clamp(18.0 / dist, 0.0, 1.0);
		c *= 1.0 + dot(n, s) * 0.62;
		c *= mix(0.80, 1.0, smoothstep(3.0, 24.0, dist));                                          // (dark down between the blades)
		// the wind, seen in the grass from far off
		float gust = texture(grain, at.xz * 0.0085 + vec2(-TIME * 0.016, -TIME * 0.007)).b * texture(grain, at.xz * 0.031 - vec2(TIME * 0.034, TIME * 0.012)).b;
		c *= 1.0 + (smoothstep(0.18, 0.55, gust) * 0.26 - 0.06) * smoothstep(8.0, 30.0, dist);
		c += c * vec3(0.30, 0.24, 0.02) * pow(max(dot(normalize(to.xz), s), 0.0), 3.0);            // light coming through it, looking toward the sun
		// drifts of flowers, too far off to be anything but dots
		float dots = texture(grain, at.xz * 0.38).r * texture(grain, at.zx * 0.017 + 0.2).g;
		c = mix(c, vec3(0.98, 0.95, 0.90), smoothstep(0.50, 0.62, dots) * 0.55 * smoothstep(10.0, 22.0, dist) * smoothstep(80.0, 40.0, dist));
	}
	ALBEDO = to_out(airy_to(c * clouded(at.xz), to, dist));
}
