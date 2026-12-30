shader_type spatial;
// Flowers in the open: like the grass, in a square that repeats round you; they come in drifts.
render_mode unshaded, shadows_disabled, cull_disabled, world_vertex_coords;
#include "res://shaders/common.gdshaderinc"

uniform sampler2D heights : filter_linear, repeat_disable;
uniform sampler2D day : filter_linear_mipmap, repeat_disable;
uniform vec4 area = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 centre;
uniform float side = 26.0;
uniform vec4 keep_off = vec4(0.0);
uniform vec2 walled = vec2(1e9, 0.0);                 // nothing between a wall and the road: right of x, as far as z
uniform float below = -0.2;
uniform float amount = 0.5;                            // how much of the field has any
uniform float wind = 1.0;
varying vec3 tint;
varying float dist;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec2 p = centre + mod(root.xz - centre + side * 0.5, side) - side * 0.5;
	vec2 uv = (p - area.xy) * area.zw;
	float y = textureLod(heights, uv, 0.0).r;
	vec2 e = abs(p - centre) / (side * 0.5);
	float k = 1.0 - smoothstep(0.82, 1.0, max(e.x, e.y));
	vec2 h = abs(p - keep_off.xy) - keep_off.zw; k *= max(h.x, h.y) < 0.0 && keep_off.z > 0.0 ? 0.0 : 1.0; if (p.x > walled.x && p.x < walled.x + 3.0 && p.y < walled.y) { k = 0.0; }
	k *= smoothstep(below, below + 0.12, y);
	float drift = sin(p.x * 0.23 + sin(p.y * 0.17) * 1.8) * sin(p.y * 0.19 + 0.7 + sin(p.x * 0.11)) * 0.5 + 0.5;
	k *= smoothstep(1.0 - amount, 1.08 - amount, drift * 0.72 + INSTANCE_CUSTOM.a * 0.28);
	float one = fract(INSTANCE_CUSTOM.a * 37.7), two = fract(INSTANCE_CUSTOM.a * 91.3); vec3 q = (VERTEX - root) * k * vec3(1.0, 0.62 + 0.75 * one, 1.0); q.xz += (vec2(two, fract(two * 7.1)) - 0.5) * 0.16 * UV.y * UV.y * k;       // (tall ones, short ones, ones that lean)
	float g = sin(TIME * 1.1 + p.x * 0.33 + p.y * 0.21) + 0.6 * sin(TIME * 2.3 + p.x * 0.9 - p.y * 0.6);
	q.xz += vec2(0.05, 0.022) * (g + 0.6) * wind * UV.y * UV.y;
	VERTEX = vec3(p.x, y - 0.01, p.y) + q;
	dist = length(VERTEX - CAMERA_POSITION_WORLD);
	float lit = dot(textureLod(day, uv, 3.0).rgb, vec3(0.3, 0.6, 0.1));
	tint = COLOR.rgb * INSTANCE_CUSTOM.rgb * clamp(0.62 + lit * 0.9, 0.0, 1.12);
	tint *= mix(vec3(0.90, 0.86, 0.84), vec3(1.04), fract(one * 5.3 + two));
	if (COLOR.a < 0.5) { tint = COLOR.rgb * clamp(0.62 + lit * 0.9, 0.0, 1.12); }                 // stems and hearts keep their own colour
	tint = airy_to(tint * clouded(p), VERTEX - CAMERA_POSITION_WORLD, dist);
}

void fragment() {
	ALBEDO = to_out(tint);
}
