shader_type spatial;
render_mode unshaded, cull_back;
// The prismatic lens of a 2x4 ft troffer. How bright (and what colour) comes from lamp_tex, the same data the
// rooms are lit with, so a dead, flickering or red fixture looks exactly as dead, flickering or red as the
// light it throws. Three tubes show through as soft bands; the lens has a fine prism texture; dead tubes
// show their blackened ends.

#include "res://scripts/world/level0_grid.gdshaderinc"

uniform float glow = 5.5;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ivec2 c = l0_cell_of(wp.xz);
	vec4 lamp = l0_lamp(c);
	float side = wp.x < float(c.x) * cell ? -1.0 : 1.0;
	float on = lamp.a == side ? 0.0 : 1.0;
	vec2 f = UV;                            // u along the fixture, v across
	float tubes = 0.0;
	for (int i = 0; i < 3; i++) {
		float v0 = 0.22 + 0.28 * float(i);
		tubes += exp(-pow((f.y - v0) / 0.085, 2.0));
	}
	float ends = smoothstep(0.0, 0.08, f.x) * smoothstep(0.0, 0.08, 1.0 - f.x);
	float edge = smoothstep(0.0, 0.05, f.y) * smoothstep(0.0, 0.05, 1.0 - f.y);
	// prisms: a fine square pyramid texture, fading out before it can shimmer
	vec2 pg = f * vec2(220.0, 110.0);
	float fw = max(fwidth(pg.x), fwidth(pg.y));
	float prism = 1.0 + 0.08 * (abs(fract(pg.x) - 0.5) + abs(fract(pg.y) - 0.5) - 0.5) * (1.0 - smoothstep(0.3, 0.8, fw));
	float profile = (0.62 + 0.38 * tubes) * mix(0.75, 1.0, ends) * mix(0.8, 1.0, edge) * prism;
	vec3 lit = lamp.rgb * on * glow * profile;
	// unlit, the lens is a dull grey-white, and dead tubes have black ends
	vec3 cold = vec3(0.075, 0.074, 0.07) * prism;
	cold *= mix(0.55, 1.0, smoothstep(0.03, 0.14, f.x) * smoothstep(0.03, 0.14, 1.0 - f.x));
	ALBEDO = lit + cold * (0.4 + 0.6 * smoothstep(0.0, 0.3, 1.0 - max(lamp.r, max(lamp.g, lamp.b))));
}
