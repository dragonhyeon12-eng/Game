shader_type spatial;
// Grass and flowers that stay where they were planted, and grow up when it's their turn.
// The instance's colour is the light where it stands. INSTANCE_CUSTOM: r, g, b = its petals; a = when it starts to grow, on the `now` clock.
render_mode unshaded, shadows_disabled, cull_disabled, world_vertex_coords;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/air.gdshaderinc"

uniform float now = 0.0;
uniform float wind = 1.0;
uniform float ends = 0.0;                              // from here on they're gone (0: never)
uniform vec4 you = vec4(0.0, -100.0, 0.0, 0.0);        // your feet, and how far round them it parts
uniform vec3 evening_tint = vec3(1.0);
varying vec3 tint;
varying float dist;
varying vec3 air;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float t = clamp((now - INSTANCE_CUSTOM.a) / 2.6, 0.0, 1.0);
	float k = t * t * (3.0 - 2.0 * t) + sin(t * 6.283) * 0.10 * t;                // a little too far, then back
	if (ends > 0.0) { k *= smoothstep(ends, ends * 0.72, distance(root, CAMERA_POSITION_WORLD)); }
	vec3 q = (VERTEX - root) * k;
	float up = UV.y;
	float g = sin(TIME * 1.2 + root.x * 1.7 + root.z * 1.1) + 0.5 * sin(TIME * 2.7 + root.x * 5.0);
	q.xz += vec2(0.020, 0.012) * g * wind * up * up;
	if (you.w > 0.0) {                                   // it bends away from your legs, and stands up again behind you
		vec2 o = root.xz - you.xz; float d = length(o), push = smoothstep(you.w, 0.06, d); q.xz += o / max(d, 0.02) * push * 0.20 * up * up; q.y *= 1.0 - push * 0.45 * up;
	}
	VERTEX = root + q;
	dist = length(VERTEX - CAMERA_POSITION_WORLD);
	float petal = step(0.98, COLOR.a), open = mix(COLOR.a, 1.0, petal);           // (alpha: petals 1; a blade's is how much light gets down to its roots past the others)
	tint = COLOR.rgb * mix(vec3(1.0), INSTANCE_CUSTOM.rgb, step(0.02, COLOR.a)) * mix(vec3(1.0), evening_tint, dusk);
	if (COLOR.a > 0.02) { tint *= mix(open, 1.0, smoothstep(0.0, 0.85, up)); } else { tint *= mix(0.55, 1.0, up); }
	if (COLOR.a > 0.02 && COLOR.a < 0.98) { tint *= vec3(0.92, 1.0, 0.70); float most = max(tint.r, tint.g); tint *= min(1.0, 0.70 / max(most, 0.01)) * 0.75 + 0.25; }          // (however bright it gets, grass stays green)
	air = vec3(0.0); tint = in_dark(tint, VERTEX, vec3(0.0, 0.5, 0.0) - normalize(VERTEX - torch.xyz) * 0.8);
	if (beam.a > 0.0 && fine > 0.5) {
		vec3 s = the_sun(), e = CAMERA_POSITION_WORLD; float k = 0.0;
		k = in_sun_soft(mix(e, VERTEX, 0.33), s, 0.8) + in_sun_soft(mix(e, VERTEX, 0.72), s, 0.8); float shade = passing_trees(way_in(VERTEX, s).xy);
		air = beam.rgb * (1.0 - exp(-k * 0.5 * shade * dist * beam.a)) * mix(1.0, beam_late, dusk);
		float lit = in_sun_soft(VERTEX + vec3(0.0, 0.02, 0.0), s, 0.0) * shade; float through = pow(max(dot((VERTEX - e) / max(dist, 0.01), s), 0.0), 2.0);
		tint *= 1.0 + (lit * (0.30 + (0.34 + petal * 0.30) * through) - 0.26) * (0.25 + 0.75 * up) * (0.4 + 0.6 * open) * (1.0 - dusk * 0.8);         // in the sun, and with it shining through
	}
}

void fragment() {
	ALBEDO = to_out(min(airy(tint, dist) * (1.0 - air * 0.75) + air, vec3(1.0)));
}
