shader_type spatial;
// Somebody up on a pole, where there's no way up. You only see them against a flash. (scripts/places/lines.gd)
// INSTANCE_CUSTOM: which one, and how soon it's there.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, blend_mix;
#include "res://shaders/common.gdshaderinc"
uniform float flash = 0.0; uniform float many = 0.0;
varying float n; varying float far_;
void vertex() {
	n = INSTANCE_CUSTOM.x; vec3 o = MODEL_MATRIX[3].xyz; vec3 c = INV_VIEW_MATRIX[3].xyz; vec3 to = o - c; far_ = length(to); vec3 s = normalize(vec3(-to.z, 0.0, to.x)); float on = step(INSTANCE_CUSTOM.y, many) * step(0.03, flash) * step(12.0, far_);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(o + (s * VERTEX.x + vec3(0.0, VERTEX.y, 0.0)) * on, 1.0)).xyz;
}
float hill(float a, float b, float k) { float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0); return mix(b, a, h) - k * h * (1.0 - h); }
float bone(vec2 p, vec2 a, vec2 b, float r) { vec2 o = b - a; return length(p - a - o * clamp(dot(p - a, o) / dot(o, o), 0.0, 1.0)) - r; }
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 1.7, (1.0 - UV.y) * 2.6); float low = fract(n * 5.3) < 0.55 ? 1.0 : 0.0; p.x *= fract(n * 9.1) < 0.5 ? 1.0 : -1.0; float up = mix(1.0, 0.56, low);          // standing, or down on its heels
	float lean = (fract(n * 3.7) - 0.3) * 0.22; vec2 hip = vec2(0.0, 0.98 * up), neck = hip + vec2(lean + 0.10 * low, 0.56), head = neck + vec2(0.06 + lean * 0.6, 0.20);
	float d = length((p - head) * vec2(1.25, 0.95)) - 0.115; d = hill(d, bone(p, hip, neck, 0.10), 0.07); d = hill(d, bone(p, neck, head, 0.04), 0.05);
	for (float s = -1.0; s < 2.0; s += 2.0) {
		vec2 foot = vec2(s * 0.10, 0.03), knee = mix(vec2(s * 0.09, 0.50), vec2(s * 0.16 + 0.22, 0.58), low); d = hill(d, min(bone(p, hip, knee, 0.062), bone(p, knee, foot, 0.045)), 0.03);
		vec2 hand = mix(vec2(s * 0.24, hip.y - 0.16), vec2(s * 0.16 + 0.26, 0.10), low), elbow = mix(vec2(s * 0.23, hip.y + 0.20), vec2(s * 0.20 + 0.14, neck.y - 0.30), low); d = hill(d, min(bone(p, neck + vec2(s * 0.12, -0.05), elbow, 0.040), bone(p, elbow, hand, 0.030)), 0.03);
	}
	float px = fwidth(p.x) * 1.2; float a = 1.0 - smoothstep(-px, px, d); if (a < 0.01) { discard; }
	ALBEDO = to_out(mix(vec3(0.004, 0.005, 0.007), haze.rgb, 1.0 - exp(-far_ * haze.a * 0.7))); ALPHA = a * smoothstep(0.03, 0.12, flash);
}
