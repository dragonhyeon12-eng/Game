shader_type spatial;
// Where you can't see any further: only the colour of the air.
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://shaders/common.gdshaderinc"
void fragment() { vec3 d = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz) * 60.0; ALBEDO = to_out(in_air(torch_air(haze.rgb, d, 60.0), d, 60.0)); }
