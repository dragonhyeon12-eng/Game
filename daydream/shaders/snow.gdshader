shader_type spatial;
// A television with nothing on.
render_mode unshaded, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"
uniform float on = 1.0;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = floor(UV * vec2(220.0, 170.0)); float t = floor(TIME * 24.0); float n = hash1(q + vec2(mod(t * 17.0, 97.0), mod(t * 5.0, 61.0))); float bar = 0.75 + 0.35 * smoothstep(0.0, 0.2, abs(fract(UV.y * 0.9 + TIME * 0.13) - 0.5)); vec2 e = abs(UV * 2.0 - 1.0); float edge = 1.0 - smoothstep(0.80, 1.04, length(max(e - 0.80, 0.0)) * 5.0 + max(e.x, e.y) * 0.6);
	vec3 c = vec3(0.70, 0.82, 1.0) * (0.10 + 0.75 * n * n) * bar * on * edge; float g = torch_glint(at, vec3(0.0, 0.0, 1.0), 200.0, CAMERA_POSITION_WORLD); ALBEDO = to_out(min(c + vec3(0.02, 0.022, 0.024) + TORCH * g * 0.1, vec3(1.0)));
}
