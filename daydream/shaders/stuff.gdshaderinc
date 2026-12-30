// What the second half of the line is made of (tools/bake/stuff.py): tiling pictures, as layers, in the order of the kinds in scripts/blocks.gd.
uniform sampler2DArray stuff : filter_linear_mipmap_anisotropic, repeat_enable;          // colour against its own average; how rough
uniform sampler2DArray stuff_relief : filter_linear_mipmap_anisotropic, repeat_enable;   // which way it slopes; how open; how much paint there is
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float age = 0.5;                               // how long it's been here
const float ACROSS[23] = float[](2.4, 1.6, 1.8, 1.53, 1.44, 0.62, 1.3, 1.5, 1.28, 1.0, 1.0, 1.2, 1.0, 1.2, 2.4, 0.9, 0.7, 1.0, 0.42, 1.6, 0.8, 0.8, 3.0);

struct Made { vec3 c; vec2 slope; float rough; float open; float paint; };

Made layer(int k, vec2 u) {
	vec3 q = vec3(vec2(u.x, -u.y) / ACROSS[k], float(k)); vec4 a = texture(stuff, q), b = texture(stuff_relief, q);
	return Made(a.rgb * 2.0, (b.rg - 0.5) / 0.8, a.a, b.b, b.a);
}

Made blend(Made a, Made b, float t) { return Made(mix(a.c, b.c, t), mix(a.slope, b.slope, t), mix(a.rough, b.rough, t), mix(a.open, b.open, t), mix(a.paint, b.paint, t)); }

// Loose stuff (grass, gravel, moss) has no lines to keep to, so a second look at it, turned, hides where it repeats.
Made loose(int k, vec2 u, float which) {
	Made a = layer(k, u); if (fine < 0.5) { return a; }
	Made b = layer(k, vec2(u.x * 0.63 - u.y * 0.53, u.x * 0.53 + u.y * 0.63) + 0.37); b.slope = vec2(b.slope.x * 0.77 + b.slope.y * 0.64, b.slope.y * 0.77 - b.slope.x * 0.64); return blend(a, b, smoothstep(0.35, 0.65, which));
}

vec3 to_light(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
vec3 to_screen(vec3 x) { x = max(x, vec3(0.0)); return pow(clamp(x * (1.0 + x / 9.0) / (1.0 + x * 0.55), 0.0, 1.0), vec3(1.0 / 2.2)); }          // (a soft shoulder: bright things go pale, and never clip)
