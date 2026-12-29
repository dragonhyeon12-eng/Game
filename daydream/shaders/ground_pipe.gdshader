shader_type spatial;
// The same ground, with a pipe through it.
render_mode unshaded, shadows_disabled, cull_back;
uniform vec4 pipe;                                     // x where it ends, y, z, radius
#define HOLE
#include "res://shaders/ground.gdshaderinc"
