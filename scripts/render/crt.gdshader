shader_type spatial;
// The face of an old television: a bulging glass tube, its picture drawn in lines of red, green and blue stripes, darker toward
// the corners, a band rolling slowly up it. Goes on a thin box (Zone.crt): the picture is on its two big sides.
uniform float power = 1.0;                // brightness; 0: off, just the dark glass
uniform vec3 tone : source_color = vec3(0.72, 0.8, 1.0);
uniform float snow = 1.0;                 // 1: static. 0: a dim, empty channel
uniform float calm = 0.0;                 // 1: the static hardly moves (Settings.epilepsy_safe)
varying vec2 q;
varying vec2 metres;

void vertex() {
	q = VERTEX.xy * 2.0;
	metres = VERTEX.xy * vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
}

float rnd(vec2 p) {
	vec3 a = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

void fragment() {
	vec2 bow = q * (1.0 + 0.055 * dot(q.yx, q.yx));
	vec2 e = abs(bow);
	float corner = length(max(e - 0.86, 0.0)) / 0.14;
	float face = 1.0 - smoothstep(0.9, 1.0, max(max(e.x, e.y), corner));
	// the tube bulges toward you
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(q.x * 0.9, q.y * 1.2, 0.0, 0.0)).xyz * 0.32);
	float beat = floor(TIME * mix(24.0, 4.0, calm));
	float lines = 240.0;
	float line = (bow.y * 0.5 + 0.5) * lines;
	vec2 cell = vec2(floor((bow.x * 0.5 + 0.5) * 210.0), floor(line));
	float grain = rnd(cell + vec2(mod(beat * 37.0, 911.0), mod(beat * 71.0, 577.0)));
	float streak = rnd(vec2(floor(cell.x / 9.0) + beat, cell.y));
	float pic = mix(0.10, grain * grain * 0.85 + 0.25 * step(0.93, streak), snow);
	float roll = fract(bow.y * 0.5 - TIME * 0.09);
	pic *= 0.75 + 0.5 * smoothstep(0.0, 0.12, roll) * smoothstep(0.34, 0.12, roll) + 0.25 * snow;
	// lines and stripes, until they're too fine to see (then only what they come to on average)
	float lw = fwidth(line);
	float scan = mix(0.62 + 0.38 * cos(line * 6.2832), 0.66, clamp(lw * 1.6 - 0.2, 0.0, 1.0));
	float across = metres.x / 0.0021;
	float sw = fwidth(across);
	vec3 stripe = 0.5 + 0.5 * cos(6.2832 * (across + vec3(0.0, 0.333, 0.667)));
	stripe = mix(stripe * 1.5, vec3(0.75), clamp(sw * 1.6 - 0.2, 0.0, 1.0));
	vec3 glow = tone * pic * scan * stripe * (1.0 - 0.45 * dot(q, q) * 0.5) * face * power * 2.2;
	ALBEDO = mix(vec3(0.006), vec3(0.018, 0.021, 0.02), face);
	ROUGHNESS = mix(0.6, 0.09, face);
	SPECULAR = 0.55;
	EMISSION = OUTPUT_IS_SRGB ? pow(max(glow, vec3(0.0)), vec3(1.0 / 2.2)) : glow;
}
