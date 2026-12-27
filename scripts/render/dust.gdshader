shader_type spatial;
// Dust hanging in the air round you: a few dozen specks in a box that goes where you go, each drifting on its own and coming in
// at the other side as it leaves (dust.gd). It all happens here, on the graphics chip, in one draw call. A speck only shows
// where a lamp lights it, so there's none in the dark.
render_mode blend_add, depth_draw_never, cull_disabled, shadows_disabled, unshaded, fog_disabled;
#include "res://scripts/render/lamp_map.gdshaderinc"

uniform float box = 7.0;              // metres
uniform float amount = 1.0;
uniform vec3 flat_light = vec3(0.0);  // where there's no lamp map: how lit the place is
varying vec3 lit;

void vertex() {
	vec3 id = INSTANCE_CUSTOM.xyz;
	float t = TIME;
	vec3 drift = vec3(sin(t * 0.11 + id.x * 40.0), sin(t * 0.07 + id.y * 50.0) * 0.6 - t * 0.0, cos(t * 0.09 + id.z * 60.0)) * 0.35;
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 p = id * box + drift + vec3(0.0, -t * 0.012 * (0.5 + id.x), 0.0);
	vec3 rel = mod(p - eye, box) - box * 0.5;
	vec3 at = eye + rel;
	float d = length(rel);
	float px = d * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);            // one pixel, there
	float size = max(mix(0.0011, 0.0028, INSTANCE_CUSTOM.w * INSTANCE_CUSTOM.w), px * 1.3);
	float faint = min(1.0, 0.0022 / size);
	float glint = 0.55 + 0.45 * sin(t * (0.6 + id.z) + id.x * 30.0);
	lit = (lamps ? lamp_air(at) : flat_light) * faint * glint * amount * smoothstep(box * 0.5, box * 0.36, d) * smoothstep(0.25, 0.7, d);
	vec3 v = (VIEW_MATRIX * vec4(at, 1.0)).xyz + vec3(VERTEX.xy * size * 2.0, 0.0);
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	vec3 c = lit * (1.0 - smoothstep(0.3, 1.0, r));
	ALBEDO = OUTPUT_IS_SRGB ? pow(c, vec3(1.0 / 2.2)) : c;
	ALPHA = clamp(max(c.r, max(c.g, c.b)) * 4.0, 0.0, 1.0);
}
