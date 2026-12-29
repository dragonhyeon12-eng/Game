shader_type spatial;
// The ground under the grass: one picture from above, plus blades painted close by, so it never looks bare between tufts.
render_mode unshaded, shadows_disabled, cull_back;
#include "res://shaders/ground.gdshaderinc"
