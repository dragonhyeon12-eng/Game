shader_type spatial;
// MEDIUM and up: varnished, enamelled or glazed things (a second, sharp highlight on top)
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#define LOOK_RICH
#define LOOK_COAT
#define ROOM_STEPS 6
#include "res://scripts/render/look.gdshaderinc"
