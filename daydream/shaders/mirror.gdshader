shader_type spatial;
// Still water, and polished floors: what the surface shows of the room, from a picture taken all round from the middle of it,
// bent to fit the room's walls (so it lines up with them wherever you stand). What's under it shows through.
render_mode unshaded, shadows_disabled, cull_disabled, world_vertex_coords, blend_mix, depth_draw_never;
#include "res://shaders/common.gdshaderinc"

uniform sampler2D around : filter_linear_mipmap, repeat_enable;
uniform sampler2D around2 : filter_linear_mipmap, repeat_enable;
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform vec3 taken_at;                                 // where the picture was taken
uniform vec3 room_min; uniform vec3 room_max;          // the walls
uniform vec3 tint = vec3(0.55, 0.78, 0.74);
uniform float body = 0.30;                             // how much of its own colour, looking straight down
uniform float shine = 1.0;
uniform float rough = 0.0;                             // blur, in mip levels
uniform float rich = 1.0;                              // (as in baked.gdshader)
uniform float lift = 1.0;
uniform float waves = 0.10;
uniform float wave_scale = 0.45;
varying vec3 at;

void vertex() { at = VERTEX; }

vec3 all_round(vec3 d) {
	vec2 uv = vec2(atan(d.x, -d.z) / 6.28318 + 0.5, acos(clamp(d.y, -1.0, 1.0)) / 3.14159);
	vec3 a = textureLod(around, uv, rough).rgb;
	a = dusk > 0.001 ? mix(a, textureLod(around2, uv, rough).rgb, dusk) : a;
	return pow(max(mix(vec3(dot(a, vec3(0.3, 0.59, 0.11))), a, rich), vec3(0.0)), vec3(lift));
}

void fragment() {
	vec3 v = normalize(at - CAMERA_POSITION_WORLD);
	vec3 n = vec3(0.0, 1.0, 0.0);
	if (waves > 0.0) {
		vec2 a = texture(ripples, at.xz * wave_scale + vec2(TIME * 0.013, TIME * 0.009)).rg - 0.5;
		vec2 b = texture(ripples, at.zx * wave_scale * 0.6 - vec2(TIME * 0.008, TIME * 0.014)).rg - 0.5;
		n = normalize(vec3((a.x + b.y) * waves, 1.0, (a.y + b.x) * waves));
	}
	vec3 r = reflect(v, n); r.y = abs(r.y) + 0.001;
	vec3 t = max((room_max - at) / r, (room_min - at) / r); float k = min(min(t.x, t.y), t.z);
	vec3 seen = all_round(normalize(at + r * k - taken_at));
	float f = clamp((0.03 + 0.97 * pow(1.0 - clamp(dot(-v, n), 0.0, 1.0), 3.2)) * shine, 0.0, 1.0);
	float al = f + body * (1.0 - f);
	ALBEDO = to_out((seen * f + tint * body * (1.0 - f) * mix(1.0, 0.55, dusk)) / max(al, 0.001));
	ALPHA = al;
}
