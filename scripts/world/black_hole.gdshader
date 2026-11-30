// A black hole, drawn on a camera-facing quad: the shadow; the photon ring hugging it; the far side of the disk
// bent up over the top and under the bottom (the halo); the near side of the disk, a thin bright band across the
// front, brighter on the side coming toward you; and the stars behind it, pulled round it by its gravity.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform float shadow_r = 0.2;
uniform float tilt = 0.06;
uniform vec3 hot : source_color = vec3(1.0, 0.9, 0.74);
uniform vec3 warm : source_color = vec3(1.0, 0.56, 0.26);
uniform vec3 cool : source_color = vec3(0.55, 0.72, 1.0);
uniform float intensity = 1.7;
uniform float fade = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) {
	float s = 0.0, a = 0.5;
	for (int k = 0; k < 4; k++) { s += a * noise(p); p *= 2.03; a *= 0.5; }
	return s;
}

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.y = -p.y;
	float r = length(p);
	float R = shadow_r;
	float ang = atan(p.y, p.x);
	// stars behind, bent round it
	vec2 q = p * (1.0 - R * R * 1.6 / max(r * r, 0.0001));
	vec2 g = q * 55.0;
	float st = step(0.982, hash(floor(g))) * smoothstep(0.32, 0.0, length(fract(g) - 0.5));
	vec3 stars = vec3(st) * 0.9 * smoothstep(1.0, 0.6, r) * step(R * 1.02, r);
	// the halo: the disk's far side, lensed over the top and under the bottom
	float hr = (r - R * 1.2) / (R * 0.34);
	float halo = exp(-hr * hr) * (0.7 + 0.3 * sign(p.y));
	halo *= 0.5 + 0.9 * fbm(vec2(ang * 7.0 + TIME * 0.1, r * 22.0));
	// the photon ring
	float pr = exp(-pow((r - R * 1.04) / (R * 0.028), 2.0)) * 1.5;
	// the near side of the disk: a thin band across the front, flaring out either side
	float x = p.x;
	float by = p.y - tilt * x;
	float w = 0.01 + 0.055 * smoothstep(R, 1.0, abs(x));
	float disk = exp(-pow(by / w, 2.0)) * smoothstep(1.0, 0.7, abs(x));
	disk *= 0.55 + 0.9 * fbm(vec2(x * 8.0 - TIME * 0.3 * sign(x), by * 36.0));
	float doppler = 1.0 + 0.6 * clamp(-x, -1.0, 1.0);
	vec3 light = (hot * (halo * 1.15 + pr) + mix(warm, hot, 0.45) * disk * 1.9) * doppler;
	light += cool * halo * 0.18 + warm * exp(-r * 3.0) * 0.22;
	float edge = smoothstep(1.0, 0.82, r);
	float inside = 1.0 - smoothstep(R * 0.985, R * 1.005, r);
	float front = clamp(disk * 2.5, 0.0, 1.0);
	vec3 col = (stars * (1.0 - inside) + light * intensity) * edge;
	float a = max(inside * (1.0 - front), clamp(dot(light, vec3(0.33)) * 0.8, 0.0, 1.0)) * edge;
	ALBEDO = col * fade;
	ALPHA = a * fade;
}
