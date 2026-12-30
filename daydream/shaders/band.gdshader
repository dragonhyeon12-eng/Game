shader_type spatial;
// A thin line of light set into a ceiling, and what it does to the ceiling round it. It wakes from one end to the other.
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
uniform vec3 colour = vec3(1.0, 0.94, 0.80);
uniform float on = 0.0;                                // 0..1: how far along it's lit
uniform float beat = 0.0;                              // a moment brighter
uniform float wide = 0.75;                             // half the strip's width, in metres (the line itself is 3.5 cm)

void fragment() {
	float d = abs(UV.y) * wide; float w = max(fwidth(d), 0.001); float line = 1.0 - smoothstep(0.035 - w * 0.5, 0.035 + w, d); line *= min(1.0, 0.07 / w);
	float halo = pow(max(1.0 - abs(UV.y), 0.0), 3.0); float lit = smoothstep(UV.x, UV.x + 0.12, on * 1.12);
	float a = max(line * (0.10 + lit), halo * lit * mix(0.42, 0.20, dusk) * (1.0 + beat));
	ALBEDO = to_out(mix(vec3(0.80, 0.80, 0.78), mix(colour, vec3(1.0, 0.985, 0.94), line), clamp(lit + 0.0, 0.0, 1.0))); ALPHA = clamp(a, 0.0, 1.0);
}
