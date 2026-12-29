shader_type spatial;
// Out of the train's windows: hills behind hills, a field, a wire that dips and rises between poles, all sliding by at their own speed.
render_mode unshaded, shadows_disabled, cull_disabled, world_vertex_coords;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/around.gdshaderinc"
#include "res://shaders/air.gdshaderinc"
uniform float ahead = 0.0;                             // 1, -1: out of the front or back window instead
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
	float deep = ahead == 0.0 ? abs(d.x) : abs(d.z);
	if (ahead != 0.0) { w = 0.0014 + fwidth(d.y / deep); }
	float a = d.y / deep;                                  // how high, as a slope
	float b = (ahead == 0.0 ? d.z : d.x) / deep;           // how far along
	float side = ahead == 0.0 ? sign(d.x) : 0.0, go = ahead == 0.0 ? gone : 210.0;
	vec3 c = mix(sky_low, sky_top, clamp(a * 1.1 + 0.05, 0.0, 1.0));
	c = mix(c, vec3(1.0, 0.97, 0.93), smoothstep(0.55, 0.95, texture(grain, vec2(b * 0.05 - go * 0.00012, a * 0.16)).b) * 0.55);
	float x1 = b + go / 420.0 + side * 2.0, x2 = b + go / 130.0 + side, x3 = b + go / 46.0;
	float h1 = 0.20 + ridge(x1 * 1.6, 1.0) * 0.12, h2 = 0.09 + ridge(x2 * 1.4, 4.0) * 0.085, h3 = 0.0 + ridge(x3 * 1.1, 2.0) * 0.040;
	c = mix(c, mix(hill_far, sky_low, 0.25), smoothstep(h1 + w, h1 - w, a));
	c = mix(c, hill_mid * (0.92 + 0.14 * smoothstep(h2 - 0.09, h2, a)), smoothstep(h2 + w, h2 - w, a));
	{                                                      // round trees, standing about on the middle hills
		float z = b * 70.0 + go + side * 40.0; float cell = floor(z / 21.0); float r = hash1(vec2(cell, side + 3.0));
		if (r > 0.38) {
			vec2 q = vec2(z - (cell + 0.32 + 0.36 * r) * 21.0, a * 70.0 - 0.6); float R = 2.0 + 3.2 * fract(r * 7.3); q.y -= R * 0.95; q.x *= 0.92;
			float d = length(q) - R * (1.0 + 0.045 * sin(atan(q.y, q.x) * 7.0 + r * 30.0) + 0.05 * sin(atan(q.y, q.x) * 3.0 + r * 70.0)); float s = 70.0 * w;
			c = mix(c, mix(vec3(0.56, 0.68, 0.52), vec3(0.76, 0.82, 0.58), clamp(q.y / R * 0.5 + 0.5, 0.0, 1.0)), smoothstep(s, -s, d));
		}
	}
	c = mix(c, hill_near * (0.90 + 0.16 * smoothstep(h3 - 0.07, h3, a)), smoothstep(h3 + w, h3 - w, a));
	if (a < -0.035) {                                      // the field: by where the ground is
		float far = (e.y + 1.1) / -a; vec2 g = vec2(far + ahead * gone, b * far + (ahead == 0.0 ? gone : 0.0));
		float n = texture(grain, g * 0.05).g * 0.6 + texture(grain, g * vec2(0.31, 0.08)).g * 0.4;
		vec3 f = field * (0.74 + n * 0.50); f = mix(f, vec3(1.0, 0.98, 0.92), smoothstep(0.76, 0.92, texture(grain, g * vec2(0.62, 0.16)).g) * smoothstep(26.0, 5.0, far) * 0.55);
		c = mix(c, mix(f, hill_near, smoothstep(8.0, 34.0, far)), smoothstep(-0.035, -0.055, a));
	}
	if (ahead != 0.0) {                                    // the rails, running off
		if (a < -0.035) { float far = (e.y + 1.1) / -a, x = abs(b * far); c = mix(c, vec3(0.66, 0.60, 0.56), smoothstep(1.7, 1.2, x) * 0.8); c = mix(c, vec3(0.50, 0.46, 0.47), smoothstep(0.06 + far * 0.004, 0.03, abs(x - 0.72))); }
	} else {                                               // the wires, 9 m away
		float z = b * 9.0 + gone; float s = fract(z / 34.0) * 2.0 - 1.0; float dip = (s * s - 1.0) * 0.075; float t = 0.0;
		for (int i = 0; i < 3; i++) { t = max(t, smoothstep(w + 0.0026, 0.0006, abs(a - (0.50 + float(i) * 0.055 + dip)))); }
		float pole = smoothstep(w + 0.011, 0.006, abs(1.0 - abs(s)) * 17.0 / 9.0) * step(a, 0.64);
		c = mix(c, vec3(0.42, 0.38, 0.42), max(t * 0.55, pole * 0.85));
	}
	c = mix(c, sky_low, 0.16);
	if (fine > 0.5) {                                      // the glass: the carriage in it, faintly, and where it's been wiped
		vec3 v = normalize(d); vec3 n = ahead == 0.0 ? vec3(sign(d.x), 0.0, 0.0) : vec3(0.0, 0.0, sign(d.z)); float nv = abs(dot(v, n)); vec3 g = e + v * ((ahead == 0.0 ? 1.42 - e.x * n.x : 7.97 - e.z * n.z) / nv);
		float f = 0.05 + 0.95 * pow(1.0 - nv, 5.0); c = mix(c, seen_from(g, reflect(v, n), 1.0), min(f * 0.85, 0.8));
		float smear = texture(grain, (ahead == 0.0 ? g.zy : g.xy) * vec2(0.9, 0.55)).b * texture(grain, (ahead == 0.0 ? g.zy : g.xy) * 3.1).r;
		c += vec3(1.0, 0.92, 0.80) * smoothstep(0.24, 0.7, smear) * (0.05 + 0.13 * pow(max(dot(v, sun_day), 0.0), 2.0)) * passing_trees(way_in(g, sun_day).xy);
	}
	ALBEDO = to_out(min(with_beams(c, e, at, FRAGCOORD.xy), vec3(1.0)));
}
