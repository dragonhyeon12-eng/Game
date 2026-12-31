shader_type spatial;
// Grass that is always round you: each tuft keeps to its own spot in a square that repeats, so walking never makes or moves any.
// A tuft takes the colour of the ground it grows from. No textures on the blades, no see-through pixels.
render_mode unshaded, shadows_disabled, cull_disabled, world_vertex_coords;
#include "res://shaders/common.gdshaderinc"

uniform sampler2D heights : filter_linear, repeat_disable;
uniform sampler2D day : filter_linear_mipmap, repeat_disable;
uniform vec4 area = vec4(0.0, 0.0, 1.0, 1.0);          // x0, z0, 1/width, 1/depth of the ground
uniform vec2 centre;                                   // the middle of the square, a little ahead of you
uniform float side = 16.0;
uniform float tall = 1.0;
uniform vec3 gain = vec3(1.0);
uniform float rich = 1.0;                              // how strong the colour is
uniform vec4 keep_off = vec4(0.0);                     // x, z, half sizes: the house
uniform vec2 walled = vec2(1e9, 0.0);                 // nothing between a wall and the road: right of x, as far as z
uniform float below = -0.2;                            // no grass lower than this (the road lies under it)
uniform vec3 sun = vec3(0.0, 1.0, 0.0);                // toward it
uniform float wind = 1.0;
uniform float patchy = 0.0;                            // this kind only grows here and there: how much of the field hasn't any
uniform vec2 patch_at = vec2(0.0);                     // (each kind has its own places)
uniform vec3 blade = vec3(0.30, 0.31, 0.17);           // what colour it is, for a lamp in the dark
uniform float dry = 0.0;                               // how straw-coloured its tips are
varying vec3 tint;
varying float up;
varying float dist;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec2 p = centre + mod(root.xz - centre + side * 0.5, side) - side * 0.5;
	vec2 uv = (p - area.xy) * area.zw;
	float y = textureLod(heights, uv, 0.0).r;
	vec2 e = abs(p - centre) / (side * 0.5);
	float k = 1.0 - smoothstep(0.80, 1.0, max(e.x, e.y));
	vec2 h = abs(p - keep_off.xy) - keep_off.zw; k *= max(h.x, h.y) < 0.0 && keep_off.z > 0.0 ? 0.0 : 1.0; if (p.x > walled.x && p.x < walled.x + 3.0 && p.y < walled.y) { k = 0.0; }
	k *= smoothstep(below, below + 0.12, y);
	k *= step(0.0, min(min(uv.x, uv.y), min(1.0 - uv.x, 1.0 - uv.y)));
	float one = fract(sin(dot(floor(root.xz * 31.0), vec2(12.99, 78.23))) * 43758.5); vec2 o = p + patch_at;                      // (its own number: the same one every time)
	if (patchy > 0.0) { float w = sin(o.x * 0.31 + 1.9 * sin(o.y * 0.17)) * sin(o.y * 0.27 + 1.4 * sin(o.x * 0.21)) * 0.5 + 0.5; k *= smoothstep(patchy, patchy + 0.22, w * 0.8 + one * 0.2); }
	float big = (0.78 + 0.46 * sin(p.x * 0.37 + sin(p.y * 0.29) * 2.0) * sin(p.y * 0.41 + 1.0)) * (0.72 + 0.56 * one);
	vec3 q = (VERTEX - root) * vec3(1.0, tall * big, 1.0) * k;
	up = UV.y;
	float g = sin(TIME * 1.1 + p.x * 0.33 + p.y * 0.21) + 0.6 * sin(TIME * 2.3 + p.x * 0.9 - p.y * 0.6);
	float flutter = sin(TIME * 5.0 + COLOR.r * 40.0 + p.x * 3.0) * 0.012;
	q.xz += (vec2(0.055, 0.025) * (g + 0.7) * wind + flutter) * up * up * tall;
	VERTEX = vec3(p.x, y - 0.02, p.y) + q;
	vec3 to = VERTEX - CAMERA_POSITION_WORLD; dist = length(to);
	vec3 base = textureLod(day, uv, 2.0).rgb * gain; base = mix(vec3(dot(base, vec3(0.35, 0.55, 0.10))), base, rich);
	float through = pow(max(dot(to / dist, sun), 0.0), 3.0);                      // light coming through the blades toward you
	base *= 0.92 + (COLOR.r - 0.5) * 0.30;
	float turn = sin(p.x * 0.13 + 1.7 * sin(p.y * 0.09)) * sin(p.y * 0.15 + 0.8) + (one - 0.5) * 1.3;                            // some yellower, some bluer
	base *= mix(vec3(0.88, 1.0, 1.16), vec3(1.16, 1.03, 0.80), clamp(turn * 0.5 + 0.5, 0.0, 1.0));
	base = mix(base, dot(base, vec3(0.35, 0.55, 0.10)) * vec3(1.26, 1.16, 0.74), clamp(COLOR.g * 0.8 + step(0.93, fract(COLOR.r * 7.0 + one)) * 0.45 * up, 0.0, 1.0) * max(dry * 0.6, 0.25));      // last year's blade, or a seed head
	tint = mix(base * 0.52, base * vec3(1.40, 1.32, 1.02) + vec3(0.10, 0.09, 0.0) * (0.35 + through * 1.6) * (streets > 0.5 ? 0.0 : 1.0), up) * clouded(p);
	if (streets > 0.5) { vec3 raw = blade * mix(0.35, 1.25, up) * (0.75 + 0.5 * one) * mix(vec3(0.85, 1.0, 0.95), vec3(1.25, 1.05, 0.7), clamp(turn * 0.5 + 0.5, 0.0, 1.0)); tint = pow(pow(tint, vec3(2.2)) * mix(0.05, 1.0, street_near(VERTEX, vec3(0.0, 1.0, 0.0)).y) + pow(raw, vec3(2.2)) * torchlit(VERTEX, normalize(vec3(0.0, 0.6, 0.0) - normalize(VERTEX - torch.xyz))), vec3(0.4545)); }
	tint = airy_to(tint, to, dist);
}

void fragment() {
	ALBEDO = to_out(tint);
}
