shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, world_vertex_coords;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D day : filter_linear_mipmap, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform vec3 tint2 = vec3(1.0);
uniform vec3 inner = vec3(0.0);                        // lit from inside (a candle in a paper boat)
varying float dist; varying vec3 at; varying vec3 n;
void vertex() { at = VERTEX; n = NORMAL; dist = length(VERTEX - CAMERA_POSITION_WORLD); POSITION = over_water(PROJECTION_MATRIX, VIEW_MATRIX * vec4(VERTEX, 1.0), VERTEX.y, CAMERA_POSITION_WORLD.y); }
void fragment() { ALBEDO = to_out(airy(min(in_dark(texture(day, UV).rgb * mix(tint, tint2, dusk), at, normalize(n)) + inner, vec3(1.0)), dist)); }
