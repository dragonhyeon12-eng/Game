shader_type spatial;
// A soft light with no edge: a candle's halo, steam, the brightness behind an open door.
render_mode unshaded, shadows_disabled, cull_disabled, blend_add, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
uniform vec3 colour = vec3(1.0, 0.72, 0.36);
uniform float strength = 0.6;
uniform float flicker = 0.0;
uniform float face_you = 1.0;

void vertex() {
	if (face_you > 0.5) {
		float s = length(MODEL_MATRIX[0].xyz), u = length(MODEL_MATRIX[1].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * u, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	}
	{ vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); POSITION = over_water(PROJECTION_MATRIX, v, (INV_VIEW_MATRIX * v).y, CAMERA_POSITION_WORLD.y); }
}

void fragment() {
	float r = length(UV - 0.5) * 2.0; float a = pow(max(1.0 - r, 0.0), 2.4);
	a *= 1.0 + flicker * 0.18 * (sin(TIME * 9.0 + NODE_POSITION_WORLD.z * 7.0) + sin(TIME * 14.3 + NODE_POSITION_WORLD.x * 5.0) * 0.6);
	ALBEDO = to_out(clamp(colour * a * strength, 0.0, 1.0));
}
