shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, world_vertex_coords, fog_disabled;          // (depth_draw_never would make it one of the see-through things, and drawn last it would cover the clouds, the stars and every glow in front of it)
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/air.gdshaderinc"
uniform float misty = 0.0;                              // 1: there are shafts of sun in the air between you and it

uniform vec3 top = vec3(0.2, 0.4, 0.8);
uniform vec3 middle = vec3(0.5, 0.7, 0.95);
uniform vec3 low = vec3(0.8, 0.9, 1.0);
uniform vec3 top2 = vec3(0.2, 0.2, 0.4);
uniform vec3 middle2 = vec3(0.6, 0.4, 0.6);
uniform vec3 low2 = vec3(1.0, 0.6, 0.6);
uniform vec3 sun = vec3(0.0, 1.0, 0.0);
uniform vec3 sun2 = vec3(0.0, -1.0, 0.0);
uniform vec3 sun_colour = vec3(1.0, 0.95, 0.8);
uniform float disc = 1.0;
uniform float glow = 0.4;
uniform sampler2D around : filter_linear, repeat_enable;
uniform float use_around = 0.0;
uniform vec3 around_evening = vec3(1.0);
uniform float stars = 0.0;
uniform sampler2D wisp : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform float wisps = 0.0;                              // thin high cloud, combed out by the wind
uniform float hills = 0.0;                               // country, all the way round, a long way off: how high
uniform vec3 hill_near = vec3(0.34, 0.47, 0.30);
uniform vec3 hill_haze = vec3(0.62, 0.78, 0.93);
uniform float storm = 0.0;                               // heavy cloud, low, going over fast; and what lights it from inside
uniform float flash = 0.0;
varying vec3 dir;

void vertex() { dir = VERTEX - NODE_POSITION_WORLD; }

vec3 grade(vec3 a, vec3 b, vec3 c, float h) {
	return h < 0.28 ? mix(c, b, smoothstep(0.0, 0.28, h)) : mix(b, a, smoothstep(0.28, 1.0, h));
}

void fragment() {
	vec3 d = normalize(dir); float h = max(d.y, 0.0);
	vec3 c = mix(grade(top, middle, low, h), grade(top2, middle2, low2, h), dusk);
	if (use_around > 0.5) {
		vec2 uv = vec2(atan(d.x, -d.z) / 6.28318 + 0.5 + TIME * 0.00022, acos(clamp(d.y, -1.0, 1.0)) / 3.14159);
		c = textureLod(around, uv, 0.0).rgb * mix(vec3(1.0), around_evening, dusk);
	}
	vec3 s = normalize(mix(sun, sun2, dusk)); float a = max(dot(d, s), 0.0);
	c += sun_colour * (glow * (pow(a, 6.0) * 0.35 + pow(a, 60.0) * 0.5) + disc * smoothstep(0.99955, 0.9997, a));
	if (wisps > 0.0 && d.y > 0.0) {
		vec2 q = d.xz / (d.y + 0.22); q = vec2(q.x * 0.9 + q.y * 0.35, q.y - q.x * 0.35); vec2 t = vec2(TIME * 0.0007, 0.0);
		q.y += (textureLod(wisp, q * vec2(0.060, 0.045) + 0.37, 3.0).b - 0.5) * 1.05 + (textureLod(wisp, q * vec2(0.16, 0.11) + 0.71, 3.0).b - 0.5) * 0.26;          // (the wind up there bends, and so do they)
		float w = textureLod(wisp, q * vec2(0.10, 0.34) + t, 0.0).b * 0.62 + textureLod(wisp, q * vec2(0.27, 1.1) + t * 1.4 + 0.3, 1.0).b * 0.38; w += (textureLod(wisp, q * vec2(0.34, 1.9) + t * 2.0, 2.0).g - 0.5) * 0.15;
		c = mix(c, mix(mix(vec3(1.0), low, 0.35), low2, dusk) + sun_colour * pow(a, 8.0) * 0.10, pow(smoothstep(0.42, 1.02, w), 1.25) * 1.25 * wisps * smoothstep(0.02, 0.22, d.y));
	}
	if (storm > 0.0) {
		vec2 q = d.xz / (max(d.y, 0.0) + 0.16); vec2 t = vec2(TIME * 0.010, TIME * 0.004); float w = textureLod(wisp, q * 0.075 + t, 2.0).b * 0.6 + textureLod(wisp, q * 0.21 + t * 1.7 + 0.4, 1.0).b * 0.4; float up = smoothstep(0.0, 0.22, d.y); c *= mix(1.0, 0.45 + 1.25 * w, up);
		float in_ = 0.30 + 0.70 * exp(-length(d - normalize(vec3(0.35, 0.42, -0.62))) * 1.9); c += vec3(0.62, 0.74, 1.0) * flash * in_ * mix(0.42, (0.10 + 1.05 * smoothstep(0.25, 0.85, w)), up);
	}
	if (stars > 0.0) {
		vec2 q = vec2(atan(d.x, d.z) * 60.0, d.y * 70.0); vec2 i = floor(q); float r = hash1(i);
		vec2 o = fract(q) - 0.5 - (vec2(hash1(i + 3.1), hash1(i + 7.7)) - 0.5) * 0.6;
		c += step(0.93, r) * smoothstep(0.09, 0.0, length(o)) * h * stars * dusk * (0.7 + 0.3 * sin(TIME * (1.0 + r * 2.0) + r * 90.0));
	}
	if (hills > 0.0 && d.y < hills * 2.2) {
		float w = atan(d.x, -d.z), y = d.y / max(length(d.xz), 0.01), px = fwidth(y) + 0.0004; vec3 to_sun = normalize(vec3(s.x, 0.0, s.z));
		for (int i = 0; i < 3; i++) {
			float n = float(i), q = w * (3.0 + n * 2.0), o = n * 2.7;                          // (whole numbers of waves, so it meets itself behind you)
			float high = (sin(q + o) * 0.42 + sin(w * (7.0 + n * 3.0) + o * 3.0) * 0.27 + sin(w * (17.0 + n * 4.0) + o) * 0.12 + sin(w * (41.0 + n * 9.0)) * 0.05 + 0.90) * hills * (1.0 - n * 0.27);
			float t = textureLod(wisp, vec2(w * 0.95493 * (2.0 + n * 2.0), 0.13 + n * 0.3), 1.0).g; high += (t - 0.4) * hills * (0.05 + 0.10 * n);          // the tops of woods
			float shade = textureLod(wisp, vec2(w * 0.95493 * (2.0 + n), y * 6.0 + n * 0.4), 1.5).b; vec3 h = mix(hill_near * (0.72 + shade * 0.62), hill_haze, 0.80 - n * 0.17); h = mix(h, hill_haze, smoothstep(high, 0.0, y) * 0.35);
			c = mix(c, h, smoothstep(high + px, high - px, y));
		}
	}
	if (misty > 0.0) { vec3 e = CAMERA_POSITION_WORLD; c = mix(c, with_beams(c, e, e + d * 160.0), misty); }
	c += (hash1(FRAGCOORD.xy) - 0.5) / 160.0;
	ALBEDO = to_out(in_air(min(c, vec3(1.0)), d * 80.0, 80.0));
}
