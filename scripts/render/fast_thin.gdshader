shader_type spatial;
// (thin things seen from both sides)
render_mode cull_disabled, diffuse_lambert, specular_disabled;
#define ROOM_STEPS 1
#include "res://scripts/render/look.gdshaderinc"
