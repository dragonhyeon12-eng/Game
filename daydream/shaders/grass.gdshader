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
uniform float below = -0.2;                            // no grass lower than this (the road lies under it)
uniform vec3 sun = vec3(0.0, 1.0, 0.0);                // toward it
uniform float wind = 1.0;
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
	vec2 h = abs(p - keep_off.xy) - keep_off.zw; k *= max(h.x, h.y) < 0.0 && keep_off.z > 0.0 ? 0.0 : 1.0;
	k *= smoothstep(below, below + 0.12, y);
	k *= step(0.0, min(min(uv.x, uv.y), min(1.0 - uv.x, 1.0 - uv.y)));
	float big = 0.75 + 0.5 * sin(p.x * 0.37 + sin(p.y * 0.29) * 2.0) * sin(p.y * 0.41 + 1.0);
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
	tint = mix(base * 0.60, base * vec3(1.28, 1.20, 0.98) + vec3(0.10, 0.09, 0.0) * (0.35 + through * 1.6), up) * clouded(p);
	tint = airy_to(tint, to, dist);
}

void fragment() {
	ALBEDO = to_out(tint);
}
