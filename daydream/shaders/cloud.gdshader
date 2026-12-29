shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D picture : filter_linear_mipmap, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform vec3 tint2 = vec3(0.8, 0.6, 0.7);
uniform float thick = 1.0;
void fragment() { vec4 t = texture(picture, UV); ALBEDO = to_out(min(t.rgb * mix(tint, tint2, dusk), vec3(1.0))); ALPHA = t.a * thick; }
