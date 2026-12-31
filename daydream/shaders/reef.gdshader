shader_type spatial;
// What grows on the bottom of the sea (tools/bake/reef.py): one draw for all of a kind in a stretch. INSTANCE_CUSTOM: its own colour. UV2.x: how much it gives.
render_mode unshaded, shadows_disabled, cull_disabled, skip_vertex_transform;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/deep.gdshaderinc"
uniform sampler2D coat : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 at; varying vec3 n; varying flat vec3 own;

void vertex() {
	vec3 home = MODEL_MATRIX[3].xyz; at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float k = home.x * 0.13 + home.z * 0.17, big = length(MODEL_MATRIX[1].xyz);
	vec2 go = vec2(sin(TIME * 0.62 + k), 0.7 * sin(TIME * 0.47 + k * 1.3 + 1.0)) + 0.35 * vec2(sin(TIME * 1.5 + at.y * 1.1 + k * 5.0), cos(TIME * 1.3 + at.y * 0.9 + k * 4.0)); at.xz += go * UV2.x * big; at.y -= dot(go, go) * UV2.x * big * 0.10;
	n = normalize(mat3(MODEL_MATRIX) * NORMAL); own = INSTANCE_CUSTOM.rgb; VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz; NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
}

void fragment() {
	vec3 c = texture(coat, UV).rgb * own; vec3 m = normalize(n), to = at - CAMERA_POSITION_WORLD; if (dot(m, to) > 0.0) { m = -m; }
	c *= mix(vec3(0.62, 0.78, 0.88), vec3(1.10, 1.12, 1.08), clamp(m.y * 0.5 + 0.5, 0.0, 1.0)); c *= 1.0 + net(at) * 1.25 * clamp(dot(m, SUNWARD) * 0.8 + 0.25, 0.0, 1.0);
	ALBEDO = to_out(clamp(through_water(c, CAMERA_POSITION_WORLD, at), vec3(0.0), vec3(1.0)));
}
