// Water's surface and what shows in it, for puddles (puddle.gdshader) and pools (water.gdshader, water_lite.gdshader).
// Needs ROOM_STEPS defined, for room_map.gdshaderinc.
//
// The reflection is a real one, near by, from MEDIUM up: mirror.gd draws the room again from below the floor, through this very
// patch of surface, so what's at a point of the picture is exactly what a mirror there would show. Further off, and on LOW,
// it's only the lamps, off the plan of the room (room_reflection), and the colour of the air.
#include "res://scripts/render/room_map.gdshaderinc"
#include "res://scripts/render/lamp_map.gdshaderinc"

uniform sampler2D ripple_tex : hint_normal, filter_linear_mipmap, repeat_enable;       // tools/textures/ripples.py
uniform sampler2D mirror_tex : source_color, hint_default_black, filter_linear, repeat_disable;
uniform vec4 mirror_rect = vec4(0.0, 0.0, 1.0, 1.0);      // x, z of a corner, then its size: the patch the picture covers
uniform float mirror_on = 0.0;
uniform float mirror_gain = 4.0;                          // (the picture's kept dark, so lamps still fit in it)

// Which way the surface leans, two layers of small waves sliding across each other. `calm`: 0 rough .. 1 glass.
vec3 wet_normal(vec2 p, float amount) {
	float t = TIME;
	vec2 a = texture(ripple_tex, p * 0.31 + vec2(t * 0.011, t * 0.007)).rg * 2.0 - 1.0;
	vec2 b = texture(ripple_tex, vec2(-p.y, p.x) * 0.53 - vec2(t * 0.009, t * 0.015)).rg * 2.0 - 1.0;
	return normalize(vec3((a.x + b.y) * amount, 1.0, (a.y + b.x) * amount));
}

// Light coming off the surface toward the eye, before Fresnel (which is the caller's: pools and puddles both use 2% head on).
vec3 wet_reflection(vec3 p, vec3 n, vec3 to_eye, float fresnel) {
	vec4 plan = room_at(p, vec3(0.0, 1.0, 0.0));
	vec3 far_off = room_reflection(p, n, to_eye, 0.05, room_ceiling(plan)) + (lamps ? lamp_air(p + vec3(0.0, 1.6, 0.0)) * 0.10 : vec3(0.02)) * fresnel;
	if (mirror_on <= 0.0) {
		return far_off;
	}
	vec2 q = (p.xz + n.xz * 0.55 - mirror_rect.xy) / mirror_rect.zw;
	vec2 e = min(q, 1.0 - q);
	float inside = smoothstep(0.0, 0.03, min(e.x, e.y)) * mirror_on;
	vec3 seen = texture(mirror_tex, clamp(vec2(q.x, 1.0 - q.y), vec2(0.0), vec2(1.0))).rgb;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	seen = pow(seen, vec3(2.2));                          // (the browser's renderer hands pictures over in screen colours)
#endif
	return mix(far_off, seen * mirror_gain * fresnel, inside);
}

float water_fresnel(float nv) { return 0.02 + 0.98 * pow(1.0 - clamp(nv, 0.0, 1.0), 5.0); }
