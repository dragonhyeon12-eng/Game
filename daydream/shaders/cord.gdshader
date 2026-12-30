shader_type spatial;
// String and wire: a strip that always faces you, never thinner than a pixel or so. UV.x: which side; UV2: how far along, how much it sways.
render_mode unshaded, shadows_disabled, cull_disabled, world_vertex_coords;
#include "res://shaders/common.gdshaderinc"
uniform vec3 colour = vec3(0.92, 0.36, 0.28);
uniform float thick = 0.012;
uniform float least = 0.0011;                          // times how far away it is
uniform float wind = 0.0;
varying float dist; varying vec3 to_;
void vertex() {
	vec3 p = VERTEX; p += vec3(sin(TIME * 0.9 + UV2.x * 0.31), sin(TIME * 1.3 + UV2.x * 0.47) * 0.5, cos(TIME * 0.7 + UV2.x * 0.23)) * wind * UV2.y;
	vec3 to = p - CAMERA_POSITION_WORLD; dist = length(to); vec3 s = cross(NORMAL, to / max(dist, 0.001)); s = length(s) > 0.001 ? normalize(s) : vec3(0.0, 1.0, 0.0);
	VERTEX = p + s * UV.x * max(thick, dist * least); to_ = to;
}
void fragment() { ALBEDO = to_out(airy_to(colour * (0.86 + 0.14 * UV.x), to_, dist)); }
