shader_type spatial;
// Dust in the light, or pollen in the open: a few dozen specks in a box that goes where you go, each drifting on its own and coming in at
// the other side as it leaves. It all happens on the graphics chip, in one draw. Indoors a speck only shows where the sun catches it.
render_mode unshaded, shadows_disabled, cull_disabled, blend_add, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/air.gdshaderinc"
uniform float box = 6.0;                               // metres
uniform float size = 1.0;
uniform float amount = 1.0;
uniform vec3 colour = vec3(1.0, 0.93, 0.80);
uniform float open = 0.0;                              // 1: out of doors, where it's all lit
uniform vec3 drift = vec3(0.02, -0.012, 0.01);         // metres a second
varying vec3 lit;

void vertex() {
	vec3 id = INSTANCE_CUSTOM.xyz; float t = TIME, w = INSTANCE_CUSTOM.w; vec3 eye = CAMERA_POSITION_WORLD;
	vec3 p = id * box + drift * t * (0.6 + w) + vec3(sin(t * 0.21 + id.x * 40.0), sin(t * 0.17 + id.y * 50.0) * 0.7, cos(t * 0.19 + id.z * 60.0)) * 0.22;
	vec3 to = mod(p - eye, box) - box * 0.5; vec3 at = eye + to; float d = length(to);
	float px = d * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y); float s = max(mix(0.0010, 0.0030, w * w) * size, px * 0.9);         // (never smaller than a dot, only fainter)
	float faint = min(1.0, 0.0026 * size / s); float toward = max(dot(to / max(d, 0.01), the_sun()), 0.0);
	float shine = open > 0.5 ? 0.30 + 0.7 * toward * toward : in_sun(at, the_sun()) * mix(1.0, beam_late, dusk) * (0.45 + toward);
	if (torch.w > 0.0) { vec3 o = normalize(at - torch.xyz); shine = shine * (1.0 - torch_way.w) + 1.5 * torch.w * smoothstep(0.80, 0.97, dot(o, torch_way.xyz)) / (1.0 + d * 0.5); }
	lit = colour * (shine * faint * amount * (0.55 + 0.45 * sin(t * (0.7 + id.z) + id.x * 30.0)) * smoothstep(box * 0.5, box * 0.34, d) * smoothstep(0.25, 0.8, d));
	POSITION = PROJECTION_MATRIX * vec4((VIEW_MATRIX * vec4(at, 1.0)).xyz + vec3(VERTEX.xy * s * 2.0, 0.0), 1.0);
}

void fragment() { float r = length(UV - 0.5) * 2.0; ALBEDO = to_out(lit * (1.0 - smoothstep(0.25, 1.0, r))); }
