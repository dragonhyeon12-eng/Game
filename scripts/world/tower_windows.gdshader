// An office tower's skin: dark glass and concrete, a grid of windows, some of them lit. (The upside-down city
// in the fall.) Windows are laid out in the tower's own space so every face gets them.
shader_type spatial;
render_mode cull_back, shadows_disabled;

uniform vec3 size = vec3(20.0, 100.0, 20.0);     // the tower's size in metres (its mesh is a unit box)
uniform float seed = 0.0;
uniform vec3 lit : source_color = vec3(1.0, 0.78, 0.5);
uniform float fade = 1.0;
varying vec3 lp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453); }

void vertex() {
	lp = VERTEX * size;
}

void fragment() {
	vec2 uv = abs(NORMAL.x) > 0.5 ? lp.zy : lp.xy;
	if (abs(NORMAL.y) > 0.5) { uv = lp.xz; }
	vec2 cell = uv / vec2(3.2, 3.6);
	vec2 f = fract(cell);
	vec2 id = floor(cell);
	float win = step(0.18, f.x) * step(f.x, 0.82) * step(0.25, f.y) * step(f.y, 0.85);
	float on = step(0.72, hash(id)) * win;
	ALBEDO = mix(vec3(0.05, 0.055, 0.07), vec3(0.08, 0.1, 0.13), win);
	ROUGHNESS = mix(0.8, 0.1, win);
	EMISSION = lit * on * (0.8 + 1.6 * hash(id + 7.0)) * fade;
}
