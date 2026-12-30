shader_type spatial;
// People. One body, bent here into walking, waiting, looking at a phone, sitting. UV: which part (skin, hair, top, legs, shoes, bag, dark, pale), how dark;
// UV2.x: which limb. The instance's colour is what they've got on; INSTANCE_CUSTOM: who they are, where in their step, what they're doing, how much they're walking.
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://shaders/common.gdshaderinc"
uniform vec3 to_key = vec3(0.10, 1.0, 0.25);
uniform vec3 key = vec3(0.34, 0.33, 0.30);
uniform vec3 above = vec3(0.72, 0.73, 0.74);
uniform vec3 below = vec3(0.44, 0.42, 0.40);
varying vec3 tint; varying vec3 n; varying float dist;

vec2 bend(vec2 yz, float a) { float c = cos(a), s = sin(a); return vec2(yz.x * c - yz.y * s, yz.x * s + yz.y * c); }
float r_(float a, float b) { return fract(sin(a * 91.17 + b * 37.7) * 4375.85); }

void vertex() {
	vec3 p = VERTEX, q = NORMAL; float me = INSTANCE_CUSTOM.x, f = INSTANCE_CUSTOM.y * 6.28318, what = floor(INSTANCE_CUSTOM.z + 0.5), go = INSTANCE_CUSTOM.w; int limb = int(UV2.x + 0.5); int part = int(UV.x + 0.5);
	float phone = what == 1.0 ? 1.0 : 0.0, sat = what >= 2.0 && what < 4.0 ? 1.0 : 0.0, strap = what == 4.0 ? 1.0 : 0.0; if (what == 3.0) { phone = 1.0; }
	float t = TIME * (0.5 + r_(me, 1.0) * 0.4) + me * 60.0;
	if (limb == 1 || limb == 2) {
		float s = limb == 1 ? 1.0 : -1.0, ph = f + (limb == 1 ? 0.0 : 3.14159); float hip = sin(ph) * 0.46 * go - 0.02 * go + sat * 1.48, knee = -(0.10 + 0.95 * pow(max(cos(ph - 0.45), 0.0), 1.5)) * go - sat * 1.44;
		float low = smoothstep(0.56, 0.44, p.y); vec2 a = bend(vec2(p.y - 0.50, p.z), knee * low) + vec2(0.50 - 0.91, 0.0); vec2 b = bend(q.yz, knee * low); float up = smoothstep(1.00, 0.84, p.y);
		a = bend(a, hip * up); b = bend(b, hip * up); p.yz = a + vec2(0.91, 0.0); q.yz = b; if (sat > 0.5 && part != 2) { p.x *= 1.15; }
	} else if (limb == 3 || limb == 4) {
		float ph = f + (limb == 3 ? 3.14159 : 0.0); float right = limb == 4 ? 1.0 : 0.0;
		float sh = sin(ph) * 0.38 * go + 0.03 + sat * 0.30, el = 0.12 + (0.25 + 0.20 * sin(ph)) * go + sat * 0.85; sh = mix(sh, 0.55, phone * right); el = mix(el, 1.72, phone * right); sh = mix(sh, 2.85, strap * right); el = mix(el, 0.30, strap * right);
		float low = smoothstep(1.17, 1.09, p.y); vec2 a = bend(vec2(p.y - 1.13, p.z), el * low) + vec2(1.13 - 1.40, 0.0); vec2 b = bend(q.yz, el * low); float up = smoothstep(1.46, 1.36, p.y); a = bend(a, sh * up); b = bend(b, sh * up); p.yz = a + vec2(1.40, 0.0); q.yz = b;
		p.x -= sign(p.x) * low * (phone * right * 0.07 + sat * 0.05);
	} else if (limb == 5) {                                 // a skirt, a coat: it goes where the knees go
		float hang = smoothstep(0.95, 0.60, p.y); p.z -= sat * hang * 0.30; p.y += sat * hang * 0.26; p.z += sin(f) * 0.05 * hang * go;
	}
	if (limb == 0 && p.y > 1.47) {                          // the head: looking about, or down at the phone
		float h = smoothstep(1.47, 1.55, p.y), yaw = (sin(t * 0.55) * 0.42 + sin(t * 1.3 + 1.0) * 0.12) * (1.0 - phone * 0.8) * (1.0 - go * 0.6), nod = phone * 0.52 + sin(t * 0.8) * 0.03; vec2 a = bend(vec2(p.y - 1.50, p.z), nod * h); p.yz = a + vec2(1.50, 0.0); q.yz = bend(q.yz, nod * h);
		float c = cos(yaw * h), s = sin(yaw * h); p.xz = vec2(p.x * c + p.z * s, -p.x * s + p.z * c); q.xz = vec2(q.x * c + q.z * s, -q.x * s + q.z * c);
	}
	if (limb != 1 && limb != 2) { float lean = go * 0.045 - sat * 0.05 + phone * 0.03; p.z -= (p.y - 0.9) * lean; p.x += sin(t * 0.7) * 0.012 * (p.y - 0.4) * (1.0 - sat); }
	p.y += abs(cos(f)) * 0.022 * go - 0.012 * go - sat * 0.43;
	vec3 skin[5] = vec3[](vec3(0.96, 0.80, 0.69), vec3(0.92, 0.73, 0.60), vec3(0.84, 0.64, 0.50), vec3(0.62, 0.44, 0.33), vec3(0.98, 0.84, 0.75));
	vec3 hair[5] = vec3[](vec3(0.13, 0.10, 0.10), vec3(0.20, 0.14, 0.12), vec3(0.35, 0.22, 0.15), vec3(0.10, 0.10, 0.12), vec3(0.62, 0.60, 0.60));
	vec3 legs[6] = vec3[](vec3(0.22, 0.27, 0.38), vec3(0.20, 0.20, 0.23), vec3(0.44, 0.48, 0.58), vec3(0.62, 0.55, 0.45), vec3(0.34, 0.31, 0.32), vec3(0.76, 0.73, 0.68));
	vec3 bags[4] = vec3[](vec3(0.25, 0.30, 0.42), vec3(0.72, 0.42, 0.32), vec3(0.22, 0.22, 0.24), vec3(0.80, 0.66, 0.36));
	vec3 c = COLOR.rgb;
	if (part == 0) { c = skin[int(r_(me, 2.0) * 4.99)]; } else if (part == 1) { c = hair[int(r_(me, 3.0) * 4.6)]; } else if (part == 3) { c = legs[int(r_(me, 4.0) * 5.99)]; }
	else if (part == 4) { c = r_(me, 5.0) > 0.5 ? vec3(0.90, 0.89, 0.87) : vec3(0.18, 0.16, 0.16); } else if (part == 5) { c = bags[int(r_(me, 6.0) * 3.99)]; if (r_(me, 7.0) < 0.45) { p = vec3(0.0, 1.2, 0.05); } }
	else if (part == 6) { c = vec3(0.10, 0.11, 0.14); if (phone < 0.5) { p = vec3(0.0, 1.2, 0.0); } } else if (part == 7) { c = vec3(0.97, 0.96, 0.94); } else if (part == 8) { c = vec3(0.80, 0.92, 1.0); if (phone < 0.5) { p = vec3(0.0, 1.2, 0.0); } }
	tint = c * UV.y; VERTEX = p; NORMAL = q; n = normalize(MODEL_NORMAL_MATRIX * q); dist = length((MODEL_MATRIX * vec4(p, 1.0)).xyz - CAMERA_POSITION_WORLD);
}

void fragment() {
	vec3 m = normalize(n) * (FRONT_FACING ? 1.0 : -1.0); float d = max(dot(m, normalize(to_key)) * 0.75 + 0.25, 0.0);
	ALBEDO = to_out(min(airy(tint * (mix(below, above, m.y * 0.5 + 0.5) + key * d), dist), vec3(1.0)));
}
