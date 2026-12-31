shader_type spatial;
// Rain: a box of it that goes about with you, each drop a streak along the way it falls. It's the torch, a lamp or a flash that shows it. (scripts/places/lines.gd)
// INSTANCE_CUSTOM: where in the box, and how it differs from the rest.
render_mode unshaded, shadows_disabled, cull_disabled, blend_add, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
uniform float roof = 0.0;
varying vec3 at; varying float seen;
const vec3 BOX = vec3(15.0, 11.0, 15.0); const vec3 WAY = vec3(0.13, -1.0, 0.07);
void vertex() {
	vec3 c = INV_VIEW_MATRIX[3].xyz; vec3 q = INSTANCE_CUSTOM.xyz * BOX; float v = 9.5 + 3.0 * INSTANCE_CUSTOM.w; q += WAY * TIME * v; vec3 o = c + mod(q - c, BOX) - BOX * 0.5;
	vec3 way = normalize(WAY); vec3 to = o - c; float d = length(to); vec3 s = normalize(cross(way, to)); float w = max(0.0016, d * 0.0011); at = o + way * VERTEX.y * (0.20 + 0.14 * INSTANCE_CUSTOM.w) + s * VERTEX.x * w * 2.0;
	seen = smoothstep(0.35, 1.0, d) * (1.0 - smoothstep(5.0, 7.4, d)) * (1.0 - roof) * 0.0016 / w; VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float a = (1.0 - p.x * p.x) * (1.0 - p.y * p.y) * seen; vec3 n = normalize(CAMERA_POSITION_WORLD - at);
	vec3 l = vec3(0.010, 0.013, 0.018) * 1.5 + torchlit(at, n) * 0.55 + street_tint * street_near(at, vec3(0.0, 1.0, 0.0)).x * 0.9 + vec3(0.62, 0.74, 1.0) * bolt.w * 0.40; ALBEDO = to_out(pow(min(l * a, vec3(1.0)), vec3(0.4545)) * smoothstep(0.0, 0.02, a));
}
