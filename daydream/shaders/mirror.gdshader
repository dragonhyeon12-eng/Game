shader_type spatial;
// Still water, and polished floors: what the surface shows of the room, from a picture taken all round from the middle of it,
// bent to fit the room's walls (so it lines up with them wherever you stand). What's under it shows through.
render_mode unshaded, shadows_disabled, cull_disabled, world_vertex_coords, blend_mix, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/around.gdshaderinc"
#include "res://shaders/air.gdshaderinc"

uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(0.55, 0.78, 0.74);
uniform float body = 0.30;                             // how much of its own colour, looking straight down
uniform float shine = 1.0;
uniform float rough = 0.0;                             // blur, in mip levels
uniform float waves = 0.10;
uniform float wave_scale = 0.45;
varying vec3 at;

void vertex() { at = VERTEX; }

void fragment() {
	vec3 v = normalize(at - CAMERA_POSITION_WORLD);
	vec3 n = vec3(0.0, 1.0, 0.0);
	if (waves > 0.0) {
		vec2 a = texture(ripples, at.xz * wave_scale + vec2(TIME * 0.013, TIME * 0.009)).rg - 0.5;
		vec2 b = texture(ripples, at.zx * wave_scale * 0.6 - vec2(TIME * 0.008, TIME * 0.014)).rg - 0.5;
		n = normalize(vec3((a.x + b.y) * waves, 1.0, (a.y + b.x) * waves));
	}
	vec3 r = reflect(v, n); r.y = abs(r.y) + 0.001;
	vec3 seen = seen_from(at, r, rough);
	if (waves > 0.0) {                                 // the sun, broken up on the ripples
		vec3 s = the_sun(); seen += beam.rgb * pow(max(dot(r, s), 0.0), 420.0) * 1.6 * in_sun(at, s) * (1.0 - dusk);
	}
	float f = clamp((0.03 + 0.97 * pow(1.0 - clamp(dot(-v, n), 0.0, 1.0), 3.2)) * shine, 0.0, 1.0);
	float al = f + body * (1.0 - f);
	vec3 c = (seen * f + tint * body * (1.0 - f) * mix(1.0, 0.55, dusk)) / max(al, 0.001);
	ALBEDO = to_out(min(with_beams(c, CAMERA_POSITION_WORLD, at, FRAGCOORD.xy), vec3(1.0)));
	ALPHA = al;
}
