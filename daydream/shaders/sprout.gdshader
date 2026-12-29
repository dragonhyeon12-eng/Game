shader_type spatial;
// Grass and flowers that stay where they were planted, and grow up when it's their turn.
// The instance's colour is the light where it stands. INSTANCE_CUSTOM: r, g, b = its petals; a = when it starts to grow, on the `now` clock.
render_mode unshaded, shadows_disabled, cull_disabled, world_vertex_coords;
#include "res://shaders/common.gdshaderinc"

uniform float now = 0.0;
uniform float wind = 1.0;
uniform vec3 evening_tint = vec3(1.0);
varying vec3 tint;
varying float dist;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float t = clamp((now - INSTANCE_CUSTOM.a) / 2.6, 0.0, 1.0);
	float k = t * t * (3.0 - 2.0 * t) + sin(t * 6.283) * 0.10 * t;                // a little too far, then back
	vec3 q = (VERTEX - root) * k;
	float up = UV.y;
	float g = sin(TIME * 1.2 + root.x * 1.7 + root.z * 1.1) + 0.5 * sin(TIME * 2.7 + root.x * 5.0);
	q.xz += vec2(0.020, 0.012) * g * wind * up * up;
	VERTEX = root + q;
	dist = length(VERTEX - CAMERA_POSITION_WORLD);
	tint = COLOR.rgb * mix(vec3(1.0), INSTANCE_CUSTOM.rgb, COLOR.a) * mix(vec3(1.0), evening_tint, dusk);
}

void fragment() {
	ALBEDO = to_out(airy(tint, dist));
}
