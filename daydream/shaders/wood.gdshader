shader_type spatial;
// Trees a long way off across a field: each is a photograph that turns to face you, standing where the ground is.
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/growing.gdshaderinc"
uniform vec3 gain = vec3(1.0);
varying float dist; varying vec4 one; varying vec3 at;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz, to = o - CAMERA_POSITION_WORLD; vec2 f = normalize(to.xz); float size = INSTANCE_CUSTOM.y; one = INSTANCE_CUSTOM;
	at = o + vec3(-f.y, 0.0, f.x) * VERTEX.x * size + vec3(0.0, VERTEX.y * size, 0.0); at.x += sin(TIME * 0.9 + o.x) * 0.012 * size * VERTEX.y * VERTEX.y; dist = length(at - CAMERA_POSITION_WORLD);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
}
void fragment() {
	vec2 q = UV; vec2 t = fwidth(q) * 512.0; vec4 c = grown(int(one.x + 0.5), vec2(one.z > 0.5 ? 1.0 - q.x : q.x, 1.0 - q.y), max(log2(max(t.x, 1.0)) - 0.5, 0.0));
	if (c.a < 0.42) { discard; }
	ALBEDO = to_out(airy_to(c.rgb * gain * mix(0.80, 1.12, one.w) * mix(0.70, 1.0, smoothstep(0.0, 0.22, 1.0 - q.y)) * clouded(at.xz), at - CAMERA_POSITION_WORLD, dist));
}
