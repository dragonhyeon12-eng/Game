shader_type spatial;
// Black water that holds the lights (THE LONG CHASE's pool halls): a dark, near-still surface with the colour of the
// lights lying on it - strongest the flatter you look across it - and every flash running down it in broken streaks.
// The colour is the corridor's running rainbow (rainbow_panel.gdshader): the same phase and spread.
// Cheap enough for phones: a few sines for the ripples, no screen reads.

uniform float blare = 1.0;   // set by the zone each frame, in step with the lights
uniform float phase = 0.0;
uniform float spread = 0.025;

vec3 hue(float h) {
	return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME;
	float a = sin(wp.x * 3.1 + t * 1.3) + sin(wp.z * 2.7 - t * 1.1) + 0.6 * sin((wp.x + wp.z) * 5.3 + t * 2.1);
	float b = cos(wp.x * 2.3 - t * 0.9) + cos(wp.z * 3.7 + t * 1.6) + 0.6 * cos((wp.x - wp.z) * 4.9 - t * 1.7);
	vec3 n = normalize(vec3(a * 0.035, 1.0, b * 0.035));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = vec3(0.0);
	METALLIC = 0.0;
	ROUGHNESS = 0.03;
	SPECULAR = 1.0;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	// the lamps' reflections, smeared by the ripples into thin broken streaks on the black
	float s = sin((wp.x + wp.z) * 1.9 + a * 0.7 - b * 0.4) * 0.5 + 0.5;
	float streak = smoothstep(0.86, 1.0, s) * (0.6 + 0.4 * sin(wp.x * 7.0 - wp.z * 6.0 + t * 3.0));
	vec3 glow = hue(fract((wp.x + wp.z) * spread - phase));
	EMISSION = glow * blare * (fres * 0.22 + streak * (0.35 + 0.4 * fres));
}
