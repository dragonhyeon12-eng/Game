shader_type spatial;
// THE LONG CHASE's ceiling panels: a rainbow running round and round down the corridor. Each panel's colour comes
// from where it is and `phase`, which the zone turns every frame; its lamps use the same formula, so the light on
// the walls matches the panel above it.

uniform float phase = 0.0;      // turns of the colour wheel so far
uniform float spread = 0.025;   // turns per metre
uniform float energy = 3.0;     // the blare

vec3 hue(float h) {
	return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 c = hue(fract((wp.x + wp.z) * spread - phase));
	ALBEDO = c;
	EMISSION = c * energy;
}
