shader_type spatial;
// Something standing on a polished floor, seen again in it: drawn below the floor, then slid along your line of sight on to it.
render_mode unshaded, shadows_disabled, cull_front, world_vertex_coords, blend_mix, depth_draw_always;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D day : filter_linear_mipmap, repeat_disable;
uniform float amount = 0.34;
uniform float floor_y = 0.004;
uniform vec3 only = vec3(0.0, 0.0, 1e6);               // nothing but what's round here: x, z, how near
varying float high; varying vec3 at; varying vec4 later;

void vertex() {
	high = VERTEX.y; at = VERTEX; { vec4 hi = floor(CUSTOM0 / 256.0), lo = CUSTOM0 - hi * 256.0; later = vec4(lo.x, hi.x, lo.y, hi.y) / 255.0; } vec3 m = vec3(VERTEX.x, -VERTEX.y, VERTEX.z); vec3 e = CAMERA_POSITION_WORLD;
	float t = (e.y - floor_y) / max(e.y - m.y, 0.001); VERTEX = e + (m - e) * t;
}

void fragment() {
	if (distance(at.xz, only.xy) > only.z) { discard; }
	vec3 l = mix(COLOR.rgb, later.rgb, dusk); vec3 c = pow(max(texture(day, UV).rgb, vec3(0.0)), vec3(2.2)) * l * l * 4.0; c = pow(clamp(c * (1.0 + c / 9.0) / (1.0 + c * 0.55), 0.0, 1.0), vec3(1.0 / 2.2));
	ALBEDO = to_out(clamp(mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 1.15) * 1.6, 0.0, 1.0)); ALPHA          // (stronger, or it only greys the floor)
		 = amount * clamp(1.15 - high * 0.55, 0.0, 1.0);
}
