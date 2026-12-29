shader_type spatial;
// Out of the train's windows: hills behind hills, a field, a wire that dips and rises between poles, all sliding by at their own speed.
render_mode unshaded, shadows_disabled, cull_disabled, world_vertex_coords;
#include "res://shaders/common.gdshaderinc"
uniform float gone = 0.0;                              // metres travelled
uniform vec3 sky_top = vec3(0.56, 0.72, 0.90);
uniform vec3 sky_low = vec3(1.0, 0.86, 0.76);
uniform vec3 hill_far = vec3(0.78, 0.80, 0.88);
uniform vec3 hill_mid = vec3(0.68, 0.79, 0.70);
uniform vec3 hill_near = vec3(0.68, 0.78, 0.50);
uniform vec3 field = vec3(0.76, 0.82, 0.50);
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 at;

void vertex() { at = VERTEX; }

float ridge(float x, float s) { return sin(x + s) * 0.5 + sin(x * 2.3 + s * 3.0) * 0.27 + sin(x * 5.1 + s) * 0.10; }

void fragment() {
	vec3 e = CAMERA_POSITION_WORLD; vec3 d = at - e; float w = 0.0014 + fwidth(d.y / abs(d.x));
	float a = d.y / abs(d.x);                              // how high, as a slope
	float b = d.z / abs(d.x);                              // how far along
	float side = sign(d.x);
	vec3 c = mix(sky_low, sky_top, clamp(a * 1.1 + 0.05, 0.0, 1.0));
	c = mix(c, vec3(1.0, 0.97, 0.93), smoothstep(0.55, 0.95, texture(grain, vec2(b * 0.05 - gone * 0.00012, a * 0.16)).b) * 0.55);
	float x1 = b + gone / 420.0 + side * 2.0, x2 = b + gone / 130.0 + side, x3 = b + gone / 46.0;
	float h1 = 0.20 + ridge(x1 * 1.6, 1.0) * 0.12, h2 = 0.09 + ridge(x2 * 1.4, 4.0) * 0.085, h3 = 0.0 + ridge(x3 * 1.1, 2.0) * 0.040;
	c = mix(c, mix(hill_far, sky_low, 0.25), smoothstep(h1 + w, h1 - w, a));
	c = mix(c, hill_mid * (0.92 + 0.14 * smoothstep(h2 - 0.09, h2, a)), smoothstep(h2 + w, h2 - w, a));
	c = mix(c, hill_near * (0.90 + 0.16 * smoothstep(h3 - 0.07, h3, a)), smoothstep(h3 + w, h3 - w, a));
	if (a < -0.035) {                                      // the field: by where the ground is
		float far = (e.y + 1.1) / -a; vec2 g = vec2(far, b * far + gone);
		float n = texture(grain, g * 0.05).g * 0.6 + texture(grain, g * vec2(0.31, 0.08)).g * 0.4;
		vec3 f = field * (0.74 + n * 0.50); f = mix(f, vec3(1.0, 0.98, 0.92), smoothstep(0.80, 0.90, texture(grain, g * 0.19).b) * smoothstep(34.0, 6.0, far) * 0.75);
		c = mix(c, mix(f, hill_near, smoothstep(8.0, 34.0, far)), smoothstep(-0.035, -0.055, a));
	}
	{                                                      // the wires, 9 m away
		float z = b * 9.0 + gone; float s = fract(z / 34.0) * 2.0 - 1.0; float dip = (s * s - 1.0) * 0.075; float t = 0.0;
		for (int i = 0; i < 3; i++) { t = max(t, smoothstep(w + 0.0026, 0.0006, abs(a - (0.50 + float(i) * 0.055 + dip)))); }
		float pole = smoothstep(w + 0.011, 0.006, abs(1.0 - abs(s)) * 17.0 / 9.0) * step(a, 0.64);
		c = mix(c, vec3(0.42, 0.38, 0.42), max(t * 0.55, pole * 0.85));
	}
	c = mix(c, sky_low, 0.16);
	ALBEDO = to_out(c);
}
