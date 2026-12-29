shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, world_vertex_coords;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D day : filter_linear_mipmap, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform vec3 tint2 = vec3(1.0);
uniform vec3 inner = vec3(0.0);                        // lit from inside (a candle in a paper boat)
varying float dist;
void vertex() { dist = length(VERTEX - CAMERA_POSITION_WORLD); }
void fragment() { ALBEDO = to_out(airy(min(texture(day, UV).rgb * mix(tint, tint2, dusk) + inner, vec3(1.0)), dist)); }
