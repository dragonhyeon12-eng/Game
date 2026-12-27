// The lamps, painted (lamp_bake.gd): a stack of floor plans, light then direction. EMISSION = lamp_glow(colour, light, shine,
// OUTPUT_IS_SRGB) adds what they light to a surface. `lamps` is false until there's a map to read (and always, where lamps shine for real).
uniform bool lamps = false;
uniform sampler2D lamp_map : hint_default_black, filter_linear, repeat_disable;
uniform vec3 lamp_min = vec3(0.0);
uniform vec3 lamp_cell = vec3(1.0);
uniform vec3 lamp_dim = vec3(1.0);
uniform float lamp_cols = 1.0;
uniform vec2 lamp_px = vec2(1.0);     // the whole picture, in pixels
uniform float lamp_half = 0.0;        // where the direction half starts, in pixels down

vec4 lamp_at(vec2 xz, float layer, float down) {
	vec2 tile = vec2(mod(layer, lamp_cols), floor(layer / lamp_cols)) * lamp_dim.xz;
	return texture(lamp_map, (tile + xz + vec2(0.0, down)) / lamp_px);
}

// Screen colours to amounts of light and back, without pow(), which adds up at every pixel (within 1% of the real curve).
vec3 to_light(vec3 c) { return c * (c * (c * 0.305306 + 0.682171) + 0.012523); }
vec3 to_screen(vec3 l) {
	vec3 a = sqrt(max(l, vec3(0.0)));
	vec3 b = sqrt(a);
	return max(0.662003 * a + 0.684122 * b - 0.323584 * sqrt(b) - 0.022541 * l, vec3(0.0));
}

// The surface's colour under that light. In the browser's renderer a shader deals in screen colours, not amounts of
// light (`srgb`), so there it's worked out in light and turned back.
vec3 lamp_glow(vec3 colour, vec3 light, vec3 shine, bool srgb) {
	return srgb ? to_screen(to_light(colour) * light + shine) : colour * light + shine;
}

// How much lamplight falls on a point facing n; with `v` (toward the eye) and a roughness, `shine` is the highlight.
// `air`: all the light there is there, whichever way it goes.
vec3 lamp_light_shine(vec3 p, vec3 n, vec3 v, float rough, out vec3 shine, out vec3 air) {
	vec3 g = (p - lamp_min) / lamp_cell;
	vec2 xz = clamp(g.xz, vec2(0.5), lamp_dim.xz - 0.5);
	float y = clamp(g.y - 0.5, 0.0, lamp_dim.y - 1.001);
	float k = floor(y);
	float f = y - k;
	vec3 c = mix(lamp_at(xz, k, 0.0).rgb, lamp_at(xz, k + 1.0, 0.0).rgb, f);
	vec3 d = mix(lamp_at(xz, k, lamp_half).rgb, lamp_at(xz, k + 1.0, lamp_half).rgb, f);
	// it points at the light: long if the light comes from one way, short if it's from all round
	vec3 dir = d / max(max(c.r, c.g), max(c.b, 1e-5));
	float l = length(dir);
	float r = min(l, 1.0);
	dir /= max(l, 1e-4);
	float nl = max(dot(n, dir), 0.0);
	shine = vec3(0.0);
	air = c;
	if (rough < 0.75 && nl > 0.0) {
		// the same highlight a real lamp gives (GGX, a dull surface's 4%, half strength as lamps have it)
		vec3 h = normalize(v + dir);
		float nh = max(dot(n, h), 0.0);
		float a = max(rough * rough, 0.02);
		float q = nh * nh * (a * a - 1.0) + 1.0;
		float spec = a * a / (q * q) / (4.0 * mix(2.0 * nl * max(dot(n, v), 0.05), nl + max(dot(n, v), 0.05), a));
		shine = c * (r * r * nl * 0.07 * min(spec, 60.0));
	}
	return c * ((1.0 - r) * 0.25 + r * nl);
}

vec3 lamp_light(vec3 p, vec3 n) {
	vec3 none;
	vec3 air;
	return lamp_light_shine(p, n, n, 1.0, none, air);
}

// How much lamplight there is in the air at a point.
vec3 lamp_air(vec3 p) {
	vec3 g = (p - lamp_min) / lamp_cell;
	vec2 xz = clamp(g.xz, vec2(0.5), lamp_dim.xz - 0.5);
	float y = clamp(g.y - 0.5, 0.0, lamp_dim.y - 1.001);
	return mix(lamp_at(xz, floor(y), 0.0).rgb, lamp_at(xz, floor(y) + 1.0, 0.0).rgb, fract(y));
}
