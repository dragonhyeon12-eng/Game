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
uniform float wet = 0.0;              // water on the glass: 1 just out of the pool, 0 dry
uniform vec3 murk = vec3(0.015, 0.10, 0.10);          // how light the water is, when you're in it
uniform float under = 0.0;            // 1: the camera is under water
// The grade: what the shadows, the middle and the lights lean toward, how far apart they are, and how much the quiet colours are brought out.
uniform vec3 low = vec3(1.0);
uniform vec3 mid = vec3(1.0);
uniform vec3 high = vec3(1.0);
uniform float contrast = 1.0;         // round the middle grey
uniform float lift = 0.0;             // what black is, if it isn't black: hazy, faded
uniform float vivid = 0.0;

// (Squares and square roots for screen colour to light and back: near enough, and nearly free.)
vec3 open_up(vec3 c) { c *= c; return c / (1.0 - 0.86 * c); }                     // the pictures end at 1; the light in them didn't
// ACES, the film academy's way from light to screen (Stephen Hill's fit of the reference and output transforms): very bright colours go toward
// white instead of turning into flat patches of themselves.
vec3 aces(vec3 x) {
	float sky = max(x.b - max(x.r, x.g), 0.0); x.rg = max(x.rg + vec2(-0.09, 0.055) * sky, vec2(0.0));          // (left alone it turns a blue sky toward violet, and pale)
	x = vec3(dot(x, vec3(0.59719, 0.35458, 0.04823)), dot(x, vec3(0.07600, 0.90834, 0.01566)), dot(x, vec3(0.02840, 0.13383, 0.83777)));
	x = (x * (x + 0.0245786) - 0.000090537) / (x * (0.983729 * x + 0.4329510) + 0.238081);
	return clamp(vec3(dot(x, vec3(1.60475, -0.53108, -0.07367)), dot(x, vec3(-0.10208, 1.10813, -0.00605)), dot(x, vec3(-0.00327, -0.07276, 1.07602))), 0.0, 1.0);
}

// Drops: one to a square, each showing the world upside down in it. xy: where to look instead, z: how much light it catches.
vec3 drops(vec2 p, float n, float slide, float many) {
	vec2 q = p * n; float col = floor(q.x); float hurry = texelFetch(snow, ivec2(int(col) & 255, int(n)), 0).r; q.y -= slide * (0.25 + hurry);
	ivec2 id = ivec2(floor(q)); vec3 r = texelFetch(snow, id & ivec2(255), 0).rgb; float there = fract(r.r * 7.13 + r.g * 3.71);
	float size = mix(0.13, 0.30, r.b) * smoothstep(0.0, 0.22, many - there);
	if (size < 0.01) { return vec3(0.0); }
	vec2 d = fract(q) - 0.5 - (r.rg - 0.5) * 0.36; d.x *= 1.0 + 0.35 * clamp(-d.y / size, 0.0, 1.0) * step(0.001, slide);
	float l = length(d) / size; float m = 1.0 - smoothstep(0.80, 1.0, l);
	float shine = smoothstep(0.34, 0.0, length(d / size - vec2(-0.32, -0.38))) * 0.45 - smoothstep(0.55, 1.0, l) * 0.16;
	return vec3(-d / n * (1.4 + 1.6 * l) * m, shine * m);
}

void fragment() {
	vec2 c = UV - 0.5; vec2 a = vec2(aspect, 1.0); float r2 = dot(c * a, c * a) * 4.0 / dot(a, a);
	float tick = still > 0.5 ? 3.0 : floor(TIME * 24.0);
	// ---- static, first half: a band that drifts up the picture now and then, and pulls the lines in it a little sideways
	float turn = TIME * 0.055, go = fract(turn); float some = step(0.35, fract(sin(floor(turn) * 91.7) * 437.5)) * (1.0 - still);
	float band = some * exp(-pow((UV.y - 1.15 + go * 1.3) * 15.0, 2.0));
	float line = texture(snow, vec2(tick * 0.37, UV.y * 1.7 + tick * 0.13)).g - 0.5;
	float tear = line * (band * 0.0028 * min(hiss, 1.5) + swell * 0.020);
	// ---- the lens
	vec2 uv = 0.5 + c * ((1.0 + bend * r2) / (1.0 + bend)); uv.x += tear;
	float catches = 0.0;
	if (wet > 0.0) {
		float t = still > 0.5 ? 0.0 : TIME; vec2 p = c * a;
		vec3 w = drops(p + 7.0, 8.0, t * 0.55 + 0.01, wet * 0.62) + drops(p + 3.0, 15.0, 0.0, wet * 0.80 - 0.05) + drops(p + 11.0, 31.0, 0.0, wet * 0.75 - 0.08);
		float sheet = smoothstep(0.80, 1.0, wet) * (1.0 - 0.8 * still);              // the first moment, when it's still running off
		w.xy += (texture(snow, vec2(p.x * 0.035, p.y * 0.012 - t * 0.02)).rg - 0.5) * sheet * 0.10;
		uv += w.xy / a; catches = w.z;
	}
	if (under > 0.0) { float t = still > 0.5 ? 0.0 : TIME; uv += vec2(sin(UV.y * 15.0 + t * 1.7), cos(UV.x * 12.0 + t * 1.3)) * 0.0045 * under; }
	uv = clamp(uv, vec2(0.001), vec2(0.999));
	vec3 col;
	if (fringe > 0.0) {
		vec2 o = c * r2 * fringe * 0.0055;
		col = vec3(textureLod(eye, uv - o, 0.0).r, textureLod(eye, uv, 0.0).g, textureLod(eye, uv + o, 0.0).b);
	} else { col = textureLod(eye, uv, 0.0).rgb; }
	// ---- the film
	float e = exposure;
	if (adapt > 0.0) { vec2 m = texture(meter, vec2(0.5)).rg; float seen = floor(m.r * 255.0 + 0.5) / 255.0 + m.g / 255.0; e *= clamp(pow(key / max(seen * seen, 0.02), adapt), 0.80, 1.35); }
	vec3 l = open_up(min(col, vec3(1.0))) * e;
	if (under > 0.0) { l = mix(l, l * vec3(0.42, 0.88, 0.86) + murk, under); }
	l = max(l * (1.0 + catches) + max(catches, 0.0) * 0.35, vec3(0.0));
	if (bloom > 0.0) { vec3 s = textureLod(soft, uv, 0.0).rgb; l += s * s * 2.2 * bloom; }
	l = mix(l / (1.0 + 0.86 * l), aces(l * 1.20), film);
	l *= 1.0 - vignette * r2 * sqrt(r2) * 0.62;
	// ---- the grade
	col = sqrt(l); float lum = dot(col, vec3(0.3, 0.59, 0.11)); col *= (lum + (contrast - 1.0) * 4.0 * lum * (1.0 - lum) * (lum - 0.42)) / max(lum, 0.001);
	float most = max(col.r, max(col.g, col.b)), least = min(col.r, min(col.g, col.b)); col = max(mix(vec3(lum), col, sat + vivid * (1.0 - (most - least) / max(most, 0.001))), vec3(0.0));
	col *= mix(mix(low, mid, smoothstep(0.0, 0.45, lum)), high, smoothstep(0.40, 0.95, lum)); col = lift + col * (1.0 - lift);
	// ---- static, second half: the noise itself, stretched along the lines as it is on tape
	if (hiss > 0.0 || swell > 0.0) {
		vec2 q = vec2(UV.x * aspect * 0.62, UV.y) * 2.6; vec2 j = vec2(fract(tick * 0.618034), fract(tick * 0.414214));
		vec3 n = texture(snow, q + j).rgb - 0.5; float w = texture(snow, q * 0.47 - j.yx).b;
		float k = hiss * (0.022 + 0.030 * lum * (1.0 - lum) * 2.0 + band * 0.075 + r2 * 0.010) + swell * 0.42;
		col += (n.r + (n.gbr - n.r) * 0.28) * k * 2.0;
		col += smoothstep(0.93, 1.0, w) * hiss * (0.05 + band * 0.18);                  // a white speck here and there
		col *= 1.0 - hiss * 0.012 * (1.0 + cos(UV.y * 1700.0));
	}
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
