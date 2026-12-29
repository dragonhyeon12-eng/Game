shader_type spatial;
// Blossom: on the tree it shivers; `falling` ones come down, turning, and start again from the top.
render_mode unshaded, shadows_disabled, cull_disabled, world_vertex_coords;
#include "res://shaders/common.gdshaderinc"
uniform float falling = 0.0;
uniform vec3 fall = vec3(1.1, 3.6, -0.5);              // how far each one travels before it starts again
uniform vec3 evening_tint = vec3(0.86, 0.62, 0.70);
varying vec3 tint;
varying float dist;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz; vec3 q = VERTEX - root; float r = INSTANCE_CUSTOM.a;
	if (falling > 0.5) {
		float t = fract(TIME * (0.055 + r * 0.03) + r * 17.0); float s = sin(TIME * 1.7 + r * 60.0);
		float a = TIME * (1.0 + r) + r * 20.0; q = vec3(q.x * cos(a) - q.y * sin(a), q.x * sin(a) + q.y * cos(a), q.z) * smoothstep(0.0, 0.06, t) * smoothstep(1.0, 0.96, t);
		root += vec3(fall.x * t + s * 0.14, -fall.y * t, fall.z * t + cos(TIME * 1.3 + r * 40.0) * 0.12);
	} else { q *= 1.0; root += vec3(sin(TIME * 1.3 + root.x * 2.0 + root.y), sin(TIME * 1.9 + root.z * 3.0) * 0.6, cos(TIME * 1.1 + root.x)) * 0.018; }
	VERTEX = root + q; dist = length(VERTEX - CAMERA_POSITION_WORLD); tint = COLOR.rgb * INSTANCE_CUSTOM.rgb * mix(vec3(1.0), evening_tint, dusk);
}

void fragment() { ALBEDO = to_out(airy(tint, dist)); }
