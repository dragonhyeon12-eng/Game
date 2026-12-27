shader_type spatial;
// A far-off tree: a flat picture of it (tools/impostors/bake.gd), always turned to face you. Lit as if it were round.
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
#include "res://scripts/render/lamp_map.gdshaderinc"
varying vec3 v_world;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[1].xyz);
	vec3 to = CAMERA_POSITION_WORLD - o;
	vec3 fwd = normalize(vec3(to.x, 0.0, to.z) + vec3(0.0, 0.0, 1e-4));
	vec3 right = vec3(fwd.z, 0.0, -fwd.x);
	mat4 turned = mat4(vec4(right * s, 0.0), vec4(0.0, s, 0.0, 0.0), vec4(fwd * s, 0.0), vec4(o, 1.0));
	v_world = (turned * vec4(VERTEX, 1.0)).xyz;
	MODELVIEW_MATRIX = VIEW_MATRIX * turned;
	NORMAL = normalize(vec3((UV.x - 0.5) * 1.6, 1.1 - UV.y, 0.6));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	if (fract(o.x * 0.37 + o.z * 0.73) > 0.5) {
		UV.x = 1.0 - UV.x;         // (half of them the other way round, so a row isn't one picture over and over)
	}
}

void fragment() {
	vec4 t = texture(picture, UV);
	ALBEDO = t.rgb;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ROUGHNESS = 1.0;
	BACKLIGHT = vec3(0.2, 0.24, 0.08);
	if (lamps) {
		EMISSION = lamp_glow(ALBEDO, lamp_light(v_world, vec3(0.0, 1.0, 0.0)) * 0.7, vec3(0.0), OUTPUT_IS_SRGB);
	}
}
