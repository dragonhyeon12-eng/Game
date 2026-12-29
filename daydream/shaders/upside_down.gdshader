shader_type spatial;
// Something standing on a polished floor, seen again in it: drawn below the floor, then slid along your line of sight on to it.
render_mode unshaded, shadows_disabled, cull_front, world_vertex_coords, blend_mix, depth_draw_always;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D day : filter_linear_mipmap, repeat_disable;
uniform sampler2D evening : filter_linear_mipmap, repeat_disable;
uniform float amount = 0.34;
uniform float floor_y = 0.004;
varying float high;

void vertex() {
	high = VERTEX.y; vec3 m = vec3(VERTEX.x, -VERTEX.y, VERTEX.z); vec3 e = CAMERA_POSITION_WORLD;
	float t = (e.y - floor_y) / max(e.y - m.y, 0.001); VERTEX = e + (m - e) * t;
}

void fragment() {
	vec3 c = mix(texture(day, UV).rgb, texture(evening, UV).rgb, dusk);
	ALBEDO = to_out(clamp(mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 1.7) * 1.9, 0.0, 1.0)); ALPHA          // (stronger, or it only greys the floor)
		 = amount * clamp(1.15 - high * 0.55, 0.0, 1.0);
}
