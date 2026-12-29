shader_type canvas_item;
// The camera: everything between the place and the screen (lens.gd). The 3D picture arrives as `eye`; it goes out through a slightly
// round lens, on to film, with a little static on it. Words and buttons are drawn afterwards and stay sharp.
render_mode unshaded, blend_disabled;

uniform sampler2D eye : filter_linear, repeat_disable;
uniform sampler2D soft : filter_linear, repeat_disable, hint_default_black;       // only what's bright, blurred
uniform sampler2D meter : filter_nearest, repeat_disable, hint_default_black;     // how bright it's been lately, in two halves
uniform sampler2D snow : filter_linear, repeat_enable;                            // 256 x 256 of nothing in particular
uniform float aspect = 1.6;
uniform float bend = 0.16;            // the fisheye: how much more of the world the corners get
uniform float hiss = 1.0;             // the static
uniform float swell = 0.0;            // more of it for a moment, on arriving somewhere
uniform float still = 0.0;            // 1: it doesn't move (for people who've asked their device for less movement)
uniform float fringe = 0.0;           // colours coming apart toward the corners
uniform float bloom = 0.0;
uniform float adapt = 0.0;            // how far the eye gets used to dark and light
uniform float key = 0.30;             // the brightness it's happiest with here
uniform float exposure = 1.0;
uniform float film = 0.55;            // how much of the film's own curve
uniform float vignette = 0.30;
uniform float sat = 1.0;              // how strong the colours are
uniform vec3 low = vec3(1.0);         // what the shadows and the lights lean toward
uniform vec3 high = vec3(1.0);

// (Squares and square roots for screen colour to light and back: near enough, and nearly free.)
vec3 open_up(vec3 c) { c *= c; return c / (1.0 - 0.86 * c); }                     // the pictures end at 1; the light in them didn't
vec3 aces(vec3 x) { return clamp(x * (2.51 * x + 0.03) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0); }

void fragment() {
	vec2 c = UV - 0.5; vec2 a = vec2(aspect, 1.0); float r2 = dot(c * a, c * a) * 4.0 / dot(a, a);
	float tick = still > 0.5 ? 3.0 : floor(TIME * 24.0);
	// ---- static, first half: a band that drifts up the picture now and then, and pulls the lines in it a little sideways
	float turn = TIME * 0.055, go = fract(turn); float some = step(0.35, fract(sin(floor(turn) * 91.7) * 437.5)) * (1.0 - still);
	float band = some * exp(-pow((UV.y - 1.15 + go * 1.3) * 15.0, 2.0));
	float line = texture(snow, vec2(tick * 0.37, UV.y * 1.7 + tick * 0.13)).g - 0.5;
	float tear = line * (band * 0.0045 * min(hiss, 1.5) + swell * 0.020);
	// ---- the lens
	vec2 uv = 0.5 + c * ((1.0 + bend * r2) / (1.0 + bend)); uv.x += tear;
	vec3 col;
	if (fringe > 0.0) {
		vec2 o = c * r2 * fringe * 0.0055;
		col = vec3(textureLod(eye, uv - o, 0.0).r, textureLod(eye, uv, 0.0).g, textureLod(eye, uv + o, 0.0).b);
	} else { col = textureLod(eye, uv, 0.0).rgb; }
	// ---- the film
	float e = exposure;
	if (adapt > 0.0) { vec2 m = texture(meter, vec2(0.5)).rg; float seen = floor(m.r * 255.0 + 0.5) / 255.0 + m.g / 255.0; e *= clamp(pow(key / max(seen * seen, 0.02), adapt), 0.80, 1.35); }
	vec3 l = open_up(min(col, vec3(1.0))) * e;
	if (bloom > 0.0) { vec3 s = textureLod(soft, uv, 0.0).rgb; l += s * s * bloom; }
	l = mix(l / (1.0 + 0.86 * l), aces(l * 0.60), film);
	l *= 1.0 - vignette * r2 * sqrt(r2) * 0.62;
	col = sqrt(l); float lum = dot(col, vec3(0.3, 0.59, 0.11));
	col = max(mix(vec3(lum), col, sat), vec3(0.0)) * mix(low, high, lum);
	// ---- static, second half: the noise itself, stretched along the lines as it is on tape
	if (hiss > 0.0 || swell > 0.0) {
		vec2 q = vec2(UV.x * aspect * 0.62, UV.y) * 2.6; vec2 j = vec2(fract(tick * 0.618034), fract(tick * 0.414214));
		vec3 n = texture(snow, q + j).rgb - 0.5; float w = texture(snow, q * 0.47 - j.yx).b;
		float k = hiss * (0.026 + 0.036 * (1.0 - lum) + band * 0.075 + r2 * 0.010) + swell * 0.42;
		col += (n.r + (n.gbr - n.r) * 0.28) * k * 2.0;
		col += smoothstep(0.93, 1.0, w) * hiss * (0.05 + band * 0.18);                  // a white speck here and there
		col *= 1.0 - hiss * 0.012 * (1.0 + cos(UV.y * 1700.0));
	}
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
