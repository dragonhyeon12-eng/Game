shader_type spatial;
// MEDIUM and up: thin things seen from both sides
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#define LOOK_RICH
#define ROOM_STEPS 6
#include "res://scripts/render/look.gdshaderinc"
