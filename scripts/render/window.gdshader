shader_type spatial;
// The glass in the houses' fronts (facade_kit), with a room behind each pane (interior.gdshaderinc) and the sky lying on it.
#include "res://scripts/render/interior.gdshaderinc"

uniform float lamp = 0.0;                 // the lit ones
uniform float day = 0.35;                 // how much daylight falls in
uniform float tall = 3.6;                 // of a storey
varying vec3 lp;
varying vec3 leye;
varying flat float id;

void vertex() {
	lp = VERTEX;
	leye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 o = MODEL_MATRIX[3].xyz;
	id = in_hash(floor(vec2(o.x * 3.1 + o.y * 1.7, o.z * 2.9 - o.y * 0.9)));
}

void fragment() {
	vec3 d = normalize(lp - leye);
	float away = -VERTEX.z;
	vec3 lo = vec3(-1.5, 0.1, lp.z - 4.4);
	vec3 hi = vec3(1.5, tall - 0.25, lp.z);
	vec3 inside = vec3(0.10, 0.10, 0.10);
	if (away < 90.0) {
		inside = room_behind(lp, d, lo, hi, id, lamp, vec3(1.0, 0.72, 0.42));
		vec4 cu = curtain(vec2(lp.x + 1.3, lp.y - 0.75), vec2(2.6, 2.1), id);
		inside = mix(inside, cu.rgb * (0.75 + lamp * vec3(0.8, 0.5, 0.25)), cu.a);
		inside = mix(inside, vec3(0.10), smoothstep(60.0, 90.0, away));
	}
	inside *= day + lamp * 0.8;
	float f = 0.04 + 0.96 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	ALBEDO = vec3(0.01);
	METALLIC = 0.0;
	SPECULAR = 0.6;
	ROUGHNESS = 0.04 + 0.05 * fract(id * 41.0);
	vec3 glow = inside * (1.0 - f);
	EMISSION = OUTPUT_IS_SRGB ? pow(glow, vec3(1.0 / 2.2)) : glow;
}
