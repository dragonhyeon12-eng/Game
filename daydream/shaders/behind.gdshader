shader_type spatial;
// What's behind everything, in a place that has no end to see: as much air as there is between you and the last thing you can see, and no edge.
render_mode unshaded, shadows_disabled, cull_disabled, world_vertex_coords, fog_disabled;
#include "res://shaders/common.gdshaderinc"
varying vec3 to;
void vertex() { to = VERTEX - NODE_POSITION_WORLD; }
void fragment() { ALBEDO = to_out(airy_to(haze.rgb, normalize(to) * 200.0, 200.0)); }
