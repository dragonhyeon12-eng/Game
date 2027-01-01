shader_type spatial;
// The drowned baths outside the glass (tools/bake/sunken.py): the same tiles as in the halls, with their light baked, the net of light going over them and
// all the water in between. UV2.x: what it's of.
render_mode unshaded, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/stuff.gdshaderinc"
#include "res://shaders/deep.gdshaderinc"
uniform sampler2D light : filter_linear_mipmap, repeat_disable;
varying vec3 at; varying vec3 n; varying flat float of;
void vertex() { at = VERTEX; n = NORMAL; of = UV2.x; }

float line(float x, float mid, float half_, float w) { return smoothstep(half_ + w, half_ - w, abs(x - mid)) * min(half_ / w, 1.0); }

void fragment() {
	vec3 m = normalize(n), eye = CAMERA_POSITION_WORLD, a = abs(m); int k = int(of + 0.5);
	if (k == 5) {                                        // windows, and the lamps: day, through old glass
		vec3 c = mix(vec3(0.80, 0.95, 0.97), vec3(1.0), 0.5 + 0.5 * sin(at.y * 0.7 + at.x * 0.3)); ALBEDO = to_out(clamp(mix(through_water(c, eye, at), c, 0.62), vec3(0.0), vec3(1.0)));
	} else {
	bool up = a.y > 0.7; vec2 p = up ? at.xz : a.x > a.z ? at.zy : at.xy, w = max(fwidth(p), vec2(0.0001)); float l = texture(light, UV).r; l = l * l * 2.2; float ww = max(w.x, w.y);
	vec4 far_ = texture(grain, p * 0.021), mid = texture(grain, p * 0.17); vec3 c; vec2 slope = vec2(0.0); float smooth_ = 0.0;
	if (k < 5) {
		Made t = layer(1, p); vec3 white = vec3(0.93, 0.955, 0.945), teal = vec3(0.33, 0.66, 0.655), navy = vec3(0.10, 0.20, 0.36); c = k == 2 ? teal : k == 3 ? navy : white;
		if (k == 0) { float y = at.y; c = mix(c, navy, max(line(y, 0.9, 0.1, ww), line(y, 2.1, 0.1, ww))); c = mix(c, teal, max(line(y, 1.5, 0.5, ww), line(y, 8.7, 0.1, ww))); c = mix(c, teal, line(y, -4.3, 0.2, ww)); }          // the same bands as in the halls
		if (k == 1) { float x = abs(fract(at.x / 5.5) - 0.5) * 5.5, z = at.y < -6.0 ? 50.6 : 34.0; c = mix(c, navy, line(x, 0.0, 0.2, ww) * step(at.z, z) * step(at.y < -6.0 ? 41.5 : 19.0, at.z)); c = mix(c, navy, line(at.z, z, 0.2, ww) * smoothstep(1.3, 1.1, x)); }          // lanes, and the T at the end of each
		vec2 id = floor(p / 0.2); float one = clamp(1.0 - ww * 6.0, 0.0, 1.0); c *= 1.0 + (hash1(id) - 0.5) * 0.13 * one; c = to_light(c) * mix(vec3(1.0), to_light(t.c * 0.5) / 0.2176, 0.6);
		vec2 g = abs(fract(p / 0.2 + 0.5) - 0.5) * 0.2, h = max(vec2(0.0045), w * 0.7), q = (1.0 - smoothstep(h - w * 0.5, h + w * 0.8, g)) * 0.0045 / h; float gl = mix(max(q.x, q.y), 0.045, clamp(ww * 11.0 - 0.6, 0.0, 1.0)); c = mix(c, vec3(0.16, 0.25, 0.25), gl * 0.75);
		c *= mix(vec3(1.0), vec3(0.62, 0.80, 0.66), smoothstep(0.50, 0.78, far_.b * 0.65 + mid.g * 0.35) * (up ? 0.55 : 0.30)) * (0.88 + 0.24 * far_.g);          // (something's growing on it, thinly)
		slope = t.slope * 0.6 + (vec2(hash1(id + 3.1), hash1(id + 9.7)) - 0.5) * 0.08 * one; smooth_ = 1.0 - gl;
	} else {
		c = k == 6 ? vec3(0.20, 0.62, 0.66) : k == 7 ? vec3(0.80, 0.84, 0.85) : vec3(0.86, 0.24, 0.20); c = to_light(c) * (0.80 + 0.35 * far_.g) * mix(vec3(1.0), vec3(0.70, 0.86, 0.74), smoothstep(0.55, 0.8, mid.b)); smooth_ = 0.8;
	}
	vec3 nt = normalize(m + (up ? vec3(slope.x, 0.0, slope.y) : a.x > a.z ? vec3(0.0, slope.y, slope.x) : vec3(slope.x, slope.y, 0.0))); float s = max(dot(nt, SUNWARD), 0.0);
	vec3 fall = mix(vec3(0.60, 0.84, 0.90), vec3(1.04, 1.06, 1.0), smoothstep(0.25, 1.3, l)) * (l + 0.10); fall *= 1.0 + net(at) * 1.5 * smoothstep(0.35, 1.1, l) * (up ? 1.0 : 0.35 + s);
	vec3 v = normalize(at - eye), r = reflect(v, nt); c = to_screen(c * fall); float f = 0.04 + 0.5 * pow(1.0 - clamp(-dot(v, nt), 0.0, 1.0), 5.0); c += (water_from(r) * f + vec3(1.0, 0.98, 0.92) * pow(max(dot(r, SUNWARD), 0.0), 60.0) * 0.5 * l) * smooth_ * 0.7;
	ALBEDO = to_out(clamp(through_water(c, eye, at), vec3(0.0), vec3(1.0)));
	}
}
