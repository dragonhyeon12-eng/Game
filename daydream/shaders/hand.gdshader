shader_type spatial;
// Your hands, and what's in them. Lit like anything that moves, by how light it is where you stand (scripts/hands.gd); light gets into skin and comes
// out redder. They're drawn as if they were nearer than they are, so they never go into a wall.
render_mode unshaded, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/stuff.gdshaderinc"
uniform sampler2D coat : filter_linear_mipmap_anisotropic, repeat_disable;          // colour; how much of a metal (1: none, 0.5: all)
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_disable;        // which way it slopes; how rough; how open
uniform vec3 to_key = vec3(0.45, 0.80, 0.40);
uniform vec3 key = vec3(0.30, 0.29, 0.25);
uniform vec3 above = vec3(0.66, 0.69, 0.74);
uniform vec3 below = vec3(0.46, 0.44, 0.42);
uniform float soft = 1.0;                              // skin: 1, a thing: 0
uniform vec4 lens_at = vec4(0.0);                      // the glass of the torch, and how bright it is
uniform float wet = 0.0;
varying vec3 at; varying vec3 n;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0), p = PROJECTION_MATRIX * v, q = PROJECTION_MATRIX * vec4(v.xyz * 0.30, 1.0); p.z = q.z / q.w * p.w; POSITION = p;
}

void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD; float dist = length(to); vec3 v = to / max(dist, 0.001), nn = normalize(n); vec4 a = texture(coat, UV), r = texture(relief, UV);
	float metal = clamp(2.0 - a.a * 2.0, 0.0, 1.0), rough = mix(r.b, 0.16, wet * 0.8), open = clamp((r.a - 0.25) / 0.75, 0.0, 1.0); vec2 slope = (r.rg - 0.5) * 2.4; vec3 base = to_light(a.rgb) * (1.0 - wet * 0.18);
	vec2 uv = vec2(UV.x, -UV.y); vec3 px = dFdx(at), py = dFdy(at); vec2 ux = dFdx(uv), uy = dFdy(uv); vec3 T = px * uy.y - py * ux.y, B = py * ux.x - px * uy.x; float s = max(dot(T, T), dot(B, B)); vec3 nt = nn;
	if (s > 0.0) { s = 1.0 / sqrt(s); nt = normalize(nn + (T * slope.x + B * slope.y) * s * sign(ux.x * uy.y - uy.x * ux.y)); }
	float skin = soft * smoothstep(0.30, 0.42, a.r - a.b + 0.22);                     // (the sleeve isn't)
	float k = 1.0 - torch_way.w; k = k * k * k; vec3 kd = normalize(to_key); float d = dot(nt, kd);
	vec3 round_ = to_light(mix(below, above, nt.y * 0.5 + 0.5)), sun = to_light(key) * 2.2;
	vec3 wrap = mix(vec3(max(d, 0.0)), vec3(smoothstep(-0.45, 1.0, d), smoothstep(-0.22, 1.0, d), smoothstep(-0.12, 1.0, d)), skin); vec3 fall = (round_ * mix(1.0, open, 0.85) + sun * wrap * mix(1.0, open, 0.5)) * k;
	if (streets > 0.5) { fall += night_sky(nt) + SODIUM * street_near(at, nt).x; }
	fall += ember_lit(at, nt);
	if (lens_at.w > 0.0) {                               // what comes back at you off whatever the torch is pointing at, and the edge of its own glass
		vec3 o = lens_at.xyz - at; float l = length(o); o /= max(l, 0.001); fall += vec3(1.0, 0.90, 0.74) * lens_at.w * (0.028 * (0.35 + 0.65 * max(dot(nt, torch_way.xyz), 0.0)) + 0.0016 * (0.25 + 0.75 * max(dot(nt, o), 0.0)) / (0.010 + l * l)) * mix(1.0, open, 0.7);
	}
	float nv = clamp(dot(-v, nt), 0.02, 1.0), l = dot(fall, vec3(0.3, 0.59, 0.11)); vec3 c = base * fall * (1.0 - 0.7 * metal);
	c += skin * vec3(0.16, 0.030, 0.014) * l * (1.0 - open * 0.6) * 0.9;                 // (between the fingers it glows a little)
	vec3 h = normalize(kd - v); float e = 2.0 / max(rough * rough * rough * rough, 0.002); vec3 f0 = mix(vec3(0.040), base, metal);
	c += sun * k * f0 * pow(max(dot(nt, h), 0.0), e) * (e + 2.0) * 0.10 * open + round_ * k * (f0 + (1.0 - f0) * pow(1.0 - nv, 5.0) * (1.0 - rough)) * mix(0.35, 1.0, metal) * open;
	ALBEDO = to_out(min(airy(to_screen(c), dist), vec3(1.0)));
}
