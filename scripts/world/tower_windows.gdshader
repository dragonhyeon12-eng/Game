// An office tower's skin: dark glass and concrete, a grid of windows, some of them lit. (The upside-down city
// in the fall.) Windows are laid out in the tower's own space so every face gets them.
shader_type spatial;
render_mode cull_back, shadows_disabled;

#include "res://scripts/render/interior.gdshaderinc"

uniform vec3 size = vec3(20.0, 100.0, 20.0);     // the tower's size in metres (its mesh is a unit box)
uniform float seed = 0.0;
uniform vec3 lit : source_color = vec3(1.0, 0.78, 0.5);
uniform float fade = 1.0;
varying vec3 lp;
varying vec3 leye;
varying vec3 ln;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453); }

void vertex() {
	lp = VERTEX * size;
	leye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz * size;
	ln = NORMAL;
}

void fragment() {
	vec2 uv = abs(ln.x) > 0.5 ? lp.zy : lp.xy;
	if (abs(ln.y) > 0.5) { uv = lp.xz; }
	vec2 cell = uv / vec2(3.2, 3.6);
	vec2 f = fract(cell);
	vec2 id = floor(cell);
	float win = step(0.18, f.x) * step(f.x, 0.82) * step(0.25, f.y) * step(f.y, 0.85);
	float on = step(0.72, hash(id)) * win;
	ALBEDO = mix(vec3(0.05, 0.055, 0.07), vec3(0.08, 0.1, 0.13), win);
	ROUGHNESS = mix(0.8, 0.1, win);
	vec3 glow = lit * (0.8 + 1.6 * hash(id + 7.0));
	if (on > 0.0 && abs(ln.y) < 0.5 && -VERTEX.z < 120.0) {        // near enough to see into
		vec3 vd = normalize(lp - leye);
		vec3 d = abs(ln.x) > 0.5 ? vec3(vd.z, vd.y, vd.x * sign(ln.x)) : vec3(vd.x, vd.y, vd.z * sign(ln.z));
		vec3 lo = vec3(id * vec2(3.2, 3.6), -5.0);
		vec3 seen = room_behind(vec3(uv, 0.0), d, lo, vec3(lo.xy + vec2(3.2, 3.4), 0.0), hash(id + 3.0), 1.0, lit) * 3.2;
		glow = mix(seen, glow, smoothstep(60.0, 120.0, -VERTEX.z));
	}
	glow *= on * fade;
	EMISSION = OUTPUT_IS_SRGB ? pow(glow, vec3(1.0 / 2.2)) : glow;
}
