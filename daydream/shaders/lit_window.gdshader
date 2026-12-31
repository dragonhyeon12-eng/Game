shader_type spatial;
// A window with the light on behind a thin curtain; and in some of them somebody, standing there. (scripts/places/nobody.gd)
// INSTANCE_CUSTOM: how much it's on, whether there's anybody (0..1), its own number, what sort of light (0 a lamp, 1 a television).
render_mode unshaded, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"
varying vec4 me; varying vec3 at;
// (from further off it's in front of the wall, not behind the glass: the house there is a plainer one)
void vertex() { me = INSTANCE_CUSTOM; at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; VERTEX += NORMAL * 0.375 * smoothstep(14.0, 18.0, length(at - CAMERA_POSITION_WORLD)); }

float hill(float a, float b, float k) { float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0); return mix(b, a, h) - k * h * (1.0 - h); }
// how far outside of them this is: a head, a neck that's a little long, shoulders, arms down
float somebody(vec2 p, float n) {
	p.x -= (n - 0.5) * 0.9; float sway = sin(TIME * (0.23 + n * 0.2) + n * 40.0) * 0.018; p.x -= sway * (p.y + 1.2); vec2 h = p - vec2((n - 0.5) * 0.10, 0.40); float t = (fract(n * 7.3) - 0.5) * 0.7; h = vec2(h.x * cos(t) - h.y * sin(t), h.x * sin(t) + h.y * cos(t));
	float d = length(h * vec2(1.22, 0.92)) - 0.150; vec2 q = p - vec2(0.0, 0.16); d = hill(d, max(abs(q.x) - 0.055, abs(q.y) - 0.13), 0.05);
	vec2 s = p - vec2(0.0, -0.42); s.y -= -abs(s.x) * 0.22; float body = length(max(abs(s) - vec2(0.20, 0.36), 0.0)) - 0.10; return hill(d, body, 0.09);
}

void fragment() {
	float on = me.x; if (on < 0.004) { discard; }
	vec2 p = UV * 2.0 - 1.0; p.y = -p.y; float w = 0.012 + 0.030 * (0.5 + 0.5 * sin(me.z * 60.0));
	float fold = 0.80 + 0.20 * sin(p.x * 21.0 + sin(p.y * 2.3 + me.z * 9.0) * 0.8 + me.z * 30.0) * (0.75 + 0.25 * sin(p.x * 47.0 + me.z * 11.0)); fold *= 0.94 + 0.06 * sin(p.x * 260.0) * sin(p.y * 260.0) * smoothstep(9.0, 3.0, length(at - CAMERA_POSITION_WORLD));
	vec2 from = vec2(sin(me.z * 17.0) * 0.6, 0.35 + 0.3 * sin(me.z * 31.0)); float near = exp(-length((p - from) * vec2(0.8, 1.0)) * 1.15);
	float tv = me.w * (0.55 + 0.30 * sin(TIME * 7.0 + me.z * 9.0) * sin(TIME * 3.1) + 0.15 * step(0.6, fract(sin(floor(TIME * 9.0)) * 437.5))); vec3 c = mix(vec3(1.0, 0.66, 0.30), vec3(0.55, 0.72, 1.0), me.w) * fold * (0.22 + 0.95 * near) * mix(1.0, tv, me.w);
	if (me.y > 0.01) { vec2 q = vec2(p.x + sin(p.y * 9.0 + me.z * 5.0) * 0.010, p.y); float d = somebody(q, me.z); c *= mix(1.0, 0.035 + 0.965 * smoothstep(-w, w * 2.4, d), me.y); }
	c *= mix(0.55, 1.0, smoothstep(1.0, 0.80, abs(p.x))) * on; vec3 to = at - CAMERA_POSITION_WORLD; ALBEDO = to_out(airy_to(min(c, vec3(1.0)), to, length(to) * 0.6));
}
