shader_type spatial;
// Fog you can walk up to: a sheet of it, drifting, thin at its edges. `ray`: a shaft of light instead, bright at the top.
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 colour = vec3(0.90, 0.90, 0.94);
uniform float strength = 0.6;
uniform float ray = 0.0;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float a;
	if (ray > 0.5) { a = smoothstep(0.0, 0.35, UV.x) * smoothstep(1.0, 0.65, UV.x) * pow(1.0 - UV.y, 1.2) * (0.75 + 0.25 * sin(UV.x * 23.0 + TIME * 0.2)); }
	else { float m = texture(grain, (at.xy + at.zy) * 0.05 + vec2(TIME * 0.006, TIME * 0.002)).b * 0.6 + texture(grain, (at.zy + at.xy) * 0.021 - vec2(TIME * 0.004, 0.0)).b * 0.6; a = smoothstep(0.18, 0.75, m) * 0.6 + 0.4; a *= smoothstep(0.0, 0.10, UV.x) * smoothstep(1.0, 0.90, UV.x); }
	ALBEDO = to_out(colour); ALPHA = clamp(a * strength, 0.0, 1.0) * smoothstep(0.15, 1.6, length(at - CAMERA_POSITION_WORLD));
}
