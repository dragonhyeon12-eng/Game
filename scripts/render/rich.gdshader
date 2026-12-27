shader_type spatial;
// MEDIUM and up
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#define LOOK_RICH
#define ROOM_STEPS 6
#include "res://scripts/render/look.gdshaderinc"
