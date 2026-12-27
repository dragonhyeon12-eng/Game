shader_type spatial;
// (thin things seen from both sides)
render_mode cull_disabled, diffuse_lambert, specular_disabled;
#define ROOM_STEPS 2
#include "res://scripts/render/look.gdshaderinc"
