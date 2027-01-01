shader_type spatial;
// String, wire, cable and tape: a strip that always faces you, never thinner than a pixel or so, with what tools/bake/yarn.py spun on it.
// UV.x: which side; UV2: how far along, how much it sways.
render_mode unshaded, shadows_disabled, cull_disabled, world_vertex_coords;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D spun : filter_linear_mipmap_anisotropic, repeat_enable;      // slope, shade, and whether there's any of it there
uniform vec3 colour = vec3(0.92, 0.36, 0.28);
uniform float row = 0.0;                               // 0 wool, 1 wire rope, 2 a cable in rubber, 3 tape
uniform float thick = 0.012;                           // from its middle to its side
uniform float least = 0.0011;                          // times how far away it is
uniform float wind = 0.0;
uniform vec3 to_key = vec3(0.3, 0.9, 0.3); uniform vec3 key = vec3(0.18); uniform vec3 above = vec3(0.86); uniform vec3 below = vec3(0.70);
varying float dist; varying vec3 to_; varying vec3 side_; varying vec3 way_; varying float across; varying float far_;
void vertex() {
	vec3 p = VERTEX; p += vec3(sin(TIME * 0.9 + UV2.x * 0.31), sin(TIME * 1.3 + UV2.x * 0.47) * 0.5, cos(TIME * 0.7 + UV2.x * 0.23)) * wind * UV2.y;
	vec3 to = p - CAMERA_POSITION_WORLD; dist = length(to); vec3 s = cross(NORMAL, to / max(dist, 0.001)); s = length(s) > 0.001 ? normalize(s) : vec3(0.0, 1.0, 0.0);
	far_ = smoothstep(0.35, 1.0, dist * least / thick); float room = mix(1.5, 1.0, far_);          // (room for its fluff; far off, only its middle)
	VERTEX = p + s * UV.x * max(thick * room, dist * least); to_ = to; side_ = s; way_ = NORMAL; across = UV.x * room / 1.5; POSITION = over_water(PROJECTION_MATRIX, VIEW_MATRIX * vec4(VERTEX, 1.0), VERTEX.y, CAMERA_POSITION_WORLD.y);
}
void fragment() {
	vec4 q = texture(spun, vec2(UV2.x / (thick * 24.0), (row + 0.5 - 0.49 * across) * 0.25));
	if (q.a < mix(0.42, -0.1, far_)) { discard; }
	vec2 n = q.rg * 2.0 - 1.0; vec3 a = normalize(way_); vec3 s = normalize(side_); vec3 up = normalize(cross(s, a)); if (dot(up, to_) > 0.0) { up = -up; }
	vec3 m = normalize(a * n.x + s * n.y + up * sqrt(max(1.0 - dot(n, n), 0.02)));
	float k = 0.92 + 0.08 * sin(UV2.x * 2.3 + sin(UV2.x * 0.71) * 2.0);          // (a little paler here, where it's been handled)
	vec3 light = mix(below, above, m.y * 0.5 + 0.5) + key * clamp(dot(m, normalize(to_key)) * 0.8 + 0.2, 0.0, 1.0);
	ALBEDO = to_out(airy_to(in_dark(colour * light * k * mix(q.b * 1.62, 1.0, far_ * 0.7), CAMERA_POSITION_WORLD + to_, m), to_, dist));
}
