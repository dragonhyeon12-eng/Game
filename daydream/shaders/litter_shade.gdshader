shader_type spatial;
// The bit of dark under each of them, that puts it on the floor.
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix, depth_draw_never, skip_vertex_transform;
#include "res://shaders/litter.gdshaderinc"
uniform vec2 fall_to = vec2(0.0);                      // which way the light pushes it, and how far
varying vec2 uv_;
void vertex() {
	vec3 p; float s, turn, sort_; vec2 l; vec4 m1, m2; uv_ = UV; at = vec3(0.0);
	if (!put_down(INSTANCE_CUSTOM, CAMERA_POSITION_WORLD, PROJECTION_MATRIX, VIEWPORT_SIZE, p, s, turn, l, sort_, m1, m2)) { me = m1; me2 = m2; POSITION = vec4(2.0, 2.0, 2.0, 1.0); }
	else {
		me = m1; me2 = m2;
		vec3 by = what == 0 ? vec3(3.4, 0.0, 3.0) : what == 1 ? vec3(2.7 + (me2.y < papers ? 1.4 : 0.0), 0.0, 1.9 + (me2.y < papers ? 1.2 : 0.0)) : vec3(2.2, 0.0, 0.20);
		float c = cos(turn), o = sin(turn); vec3 v = VERTEX * by * s; at = vec3(p.x + c * v.x + o * v.z + fall_to.x * s, p.y + 0.0025, p.z - o * v.x + c * v.z + fall_to.y * s);
		vec4 e = VIEW_MATRIX * vec4(at, 1.0); VERTEX = e.xyz; POSITION = over_water(PROJECTION_MATRIX, e, at.y, CAMERA_POSITION_WORLD.y);
	}
}
void fragment() { float r = length(uv_ - 0.5) * 2.0; ALBEDO = vec3(0.0); float k = 1.0 - smoothstep(0.15, 1.0, r); ALPHA = k * k * (what == 2 ? 0.34 : what == 1 ? 0.50 : 0.62) * (1.0 - haze.a * 0.0) * exp(-length(at - CAMERA_POSITION_WORLD) * haze.a); }
