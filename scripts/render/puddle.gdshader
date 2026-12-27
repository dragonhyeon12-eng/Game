shader_type spatial;
// Water lying on a floor (Zone.puddle). It has no colour of its own: it darkens what it has soaked into and throws back the
// light. Its outline comes from the dirt map, so no two are the same; toward the edge it's only damp.
render_mode blend_premul_alpha, unshaded, depth_draw_never, cull_back, shadows_disabled;
#define ROOM_STEPS 2
#include "res://scripts/render/wet.gdshaderinc"

uniform sampler2D wear_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec2 half_size = vec2(1.0);
uniform float drip = 0.0;             // > 0: something's dripping into the middle of it, every so many seconds
varying vec3 world;
varying vec2 at;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at = UV * 2.0 - 1.0;
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz *= 0.997;                   // (a hair nearer than the floor it lies on, however far away)
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	vec2 p = world.xz;
	// its outline: a blob pushed about by the dirt map (and always gone before the edge of its patch)
	vec4 g = texture(wear_tex, p * 0.093 + 0.37);
	vec4 h = texture(wear_tex, p * 0.29 + 0.11);
	vec2 off = (vec2(g.r, g.g) - 0.5) * 1.1 + (vec2(h.g, h.r) - 0.5) * 0.35;
	float shape = 0.8 - length(at + off) + (h.r - 0.5) * 0.25;
	float rim = smoothstep(0.98, 0.75, max(abs(at.x), abs(at.y)));
	shape = min(shape, shape * rim + (rim - 1.0) * 0.4);
	float water = smoothstep(0.08, 0.13, shape);
	float damp = smoothstep(-0.04, 0.18, shape);
	vec3 n = wet_normal(p, 0.012);
	if (drip > 0.0) {
		float t = mod(TIME, drip);
		float r = length(at * half_size);
		float ring = exp(-pow((r - t * 0.42) * 9.0, 2.0)) * exp(-t * 1.6);
		n = normalize(n + vec3(at.x, 0.0, at.y) / max(length(at), 0.01) * sin((r - t * 0.42) * 60.0) * ring * 0.14);
	}
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - world);
	float f = water_fresnel(dot(n, to_eye));
	vec3 glow = wet_reflection(world, n, to_eye, f) * water;
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(glow, vec3(0.0)), vec3(1.0 / 2.2)) : glow;
	ALPHA = 1.0 - (1.0 - damp * 0.42) * (1.0 - f * water);
}
