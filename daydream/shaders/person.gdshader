shader_type spatial;
// People. A few bodies (tools/bake/people.py), bent here into walking, waiting, looking at a phone, sitting. UV: which part (skin, hair, top, legs, shoes,
// bag, dark, pale, a screen, lips, eyes, what's under the jacket), how much light gets to it; UV2: which limb, and how much it goes with it. The instance's colour is what they've got on; INSTANCE_CUSTOM: who they are, where in their step, what they're doing, how much they're walking.
render_mode unshaded, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/stuff.gdshaderinc"
uniform vec3 to_key = vec3(0.10, 1.0, 0.25);
uniform vec3 key = vec3(0.34, 0.33, 0.30);
uniform vec3 above = vec3(0.72, 0.73, 0.74);
uniform vec3 below = vec3(0.44, 0.42, 0.40);
uniform vec3 sun_c = vec3(1.9, 1.6, 1.15);              // where the sun gets in
varying vec3 tint; varying vec3 n; varying float dist; varying vec3 at; varying vec3 was; varying vec4 what_; varying flat float self;          // (who they are: the very same number all over, or a pattern comes and goes in patches)


vec2 bend(vec2 yz, float a) { float c = cos(a), s = sin(a); return vec2(yz.x * c - yz.y * s, yz.x * s + yz.y * c); }
float r_(float a, float b) { return fract(sin(a * 91.17 + b * 37.7) * 4375.85); }

void vertex() { self = INSTANCE_CUSTOM.x;
	vec3 p = VERTEX, q = NORMAL; float me = INSTANCE_CUSTOM.x, f = INSTANCE_CUSTOM.y * 6.28318, what = floor(INSTANCE_CUSTOM.z + 0.5), go = INSTANCE_CUSTOM.w; int limb = int(UV2.x + 0.5); int part = int(UV.x + 0.5);
	float phone = what == 1.0 ? 1.0 : 0.0, sat = what >= 2.0 && what < 4.0 ? 1.0 : 0.0, strap = what == 4.0 ? 1.0 : 0.0; if (what == 3.0) { phone = 1.0; }
	float w = UV2.y; vec3 rest = p; float t = TIME * (0.5 + r_(me, 1.0) * 0.4) + me * 60.0;
	if (limb == 1 || limb == 2) {
		float s = limb == 1 ? 1.0 : -1.0, ph = f + (limb == 1 ? 0.0 : 3.14159); float hip = sin(ph) * 0.46 * go - 0.02 * go + sat * 1.48, knee = -(0.10 + 0.95 * pow(max(cos(ph - 0.45), 0.0), 1.5)) * go - sat * 1.44;
		float low = smoothstep(0.56, 0.44, p.y); vec2 a = bend(vec2(p.y - 0.50, p.z), knee * low) + vec2(0.50 - 0.91, 0.0); vec2 b = bend(q.yz, knee * low); float up = 1.0;
		up *= w; a = bend(a, hip * up); b = bend(b, hip * up); p.yz = a + vec2(0.91, 0.0); q.yz = b; if (sat > 0.5 && part != 2) { p.x *= 1.15; }
	} else if (limb == 3 || limb == 4) {
		float ph = f + (limb == 3 ? 3.14159 : 0.0); float right = limb == 4 ? 1.0 : 0.0;
		float sh = sin(ph) * 0.38 * go + 0.03 + sat * 0.30, el = 0.12 + (0.25 + 0.20 * sin(ph)) * go + sat * 0.85; sh = mix(sh, 0.55, phone * right); el = mix(el, 1.72, phone * right); sh = mix(sh, 2.85, strap * right); el = mix(el, 0.30, strap * right);
		float low = smoothstep(1.17, 1.09, p.y); vec2 a = bend(vec2(p.y - 1.13, p.z), el * low) + vec2(1.13 - 1.40, 0.0); vec2 b = bend(q.yz, el * low); float up = w; a = bend(a, sh * up); b = bend(b, sh * up); p.yz = a + vec2(1.40, 0.0); q.yz = b;
		p.x -= sign(p.x) * low * (phone * right * 0.07 + sat * 0.05);
	} else if (limb == 5) {                                 // a skirt, a coat: it goes where the knees go
		float hang = smoothstep(0.95, 0.60, p.y); p.z -= sat * hang * 0.30; p.y += sat * hang * 0.26; p.z += sin(f) * 0.05 * hang * go;
	}
	if (limb == 0 && p.y > 1.45) {                          // the head: looking about, or down at the phone
		float h = smoothstep(1.45, 1.56, p.y), yaw = (sin(t * 0.55) * 0.42 + sin(t * 1.3 + 1.0) * 0.12) * (1.0 - phone * 0.8) * (1.0 - go * 0.6), nod = phone * 0.52 + sin(t * 0.8) * 0.03; vec2 a = bend(vec2(p.y - 1.50, p.z), nod * h); p.yz = a + vec2(1.50, 0.0); q.yz = bend(q.yz, nod * h);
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
	else if (part == 9) { c = skin[int(r_(me, 2.0) * 4.99)] * vec3(0.86, 0.62, 0.60); } else if (part == 10) { c = vec3(0.90, 0.88, 0.86); } else if (part == 11) { c = vec3(0.13, 0.09, 0.07); } else if (part == 12) { c = r_(me, 8.0) > 0.4 ? vec3(0.95, 0.94, 0.91) : vec3(0.62, 0.30, 0.27); }
	tint = c; VERTEX = p; NORMAL = q; n = normalize(MODEL_NORMAL_MATRIX * q); at = (MODEL_MATRIX * vec4(p, 1.0)).xyz; dist = length(at - CAMERA_POSITION_WORLD); was = rest; what_ = vec4(float(part), UV.y, me, 0.0); POSITION = over_water(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), at.y, CAMERA_POSITION_WORLD.y);
}

void fragment() {
	int part = int(what_.x + 0.5); vec3 m = normalize(n); float ao = what_.y; vec3 c = to_light(tint); float me = self; vec2 g = abs(normalize(NORMAL).x) > 2.0 ? was.zy : vec2(was.x + was.z, was.y); bool cloth = part == 2 || part == 3 || part == 12 || part == 5;
	float close = clamp(1.6 - dist * 0.25, 0.0, 1.0); float open = 1.0;
	if (cloth) {
		if (part == 2) {                                    // some of them have something on it
			float kind = r_(me, 9.0); if (kind < 0.13) { c = mix(c, vec3(0.80, 0.78, 0.72), smoothstep(0.42, 0.46, abs(fract(was.y / 0.046) - 0.5) + 0.2) * step(was.y, 1.40) * 0.75); } else if (kind < 0.20) { vec2 q = abs(fract(vec2(was.x + was.z * 0.4, was.y) / 0.07) - 0.5); c *= 1.0 - 0.32 * (smoothstep(0.20, 0.24, q.x) + smoothstep(0.20, 0.24, q.y)) * 0.8; }
		}
		if (part == 3 && r_(me, 4.0) * 5.99 < 1.0) { float rub = texture(grain, was.xy * 0.9 + me).g; c *= 0.80 + 0.55 * rub * smoothstep(0.35, 0.75, 1.0 - abs(was.y - 0.62) * 1.4); }          // jeans, gone pale on the thigh
		if (close > 0.0 && fine > 0.5) { Made o = layer(18, vec2(atan(was.x, was.z) * 0.16, was.y)); c *= mix(vec3(1.0), o.c, close); open = mix(1.0, o.open, close * 0.8); }
	}
	if (part == 1) { float st = texture(grain, vec2(atan(was.x, was.z + 0.02) * 1.9, was.y * 0.35)).b; c *= 0.62 + 0.85 * st; }
	vec3 v = normalize(at - CAMERA_POSITION_WORLD); float nv = clamp(dot(-v, m), 0.0, 1.0);
	float d = max(dot(m, normalize(to_key)) * 0.75 + 0.25, 0.0); vec3 fall = to_light(mix(below, above, m.y * 0.5 + 0.5)) * (0.25 + 0.75 * ao) * ao * 1.05 + to_light(key) * d * ao; fall *= 0.70 + 0.30 * smoothstep(0.0, 0.9, was.y);          // (less of it down among everybody's legs)
	vec3 s = the_sun(); float in_ = opens > 0 ? through(at + m * 0.03) : 0.0; float face = max(dot(m, s), 0.0); fall += sun_c * in_ * face * smoothstep(0.5, 0.8, ao);
	vec3 o = c * fall * open; if (part == 0 || part == 9) { o += c * vec3(0.30, 0.10, 0.05) * (sun_c * in_ * smoothstep(-0.35, 0.25, dot(m, s)) * 0.5 + fall * 0.12); }          // (light gets into skin, and comes out redder)
	float rim = pow(1.0 - nv, 4.0); o += fall * rim * (cloth ? 0.10 : 0.06) + in_ * sun_c * pow(clamp(dot(v, s), 0.0, 1.0), 3.0) * pow(1.0 - nv, 3.0) * 0.55;          // the edge of them, with the sun behind
	if (part == 1) { vec3 h = normalize(s - v); o += (fall * 0.10 + sun_c * in_ * 0.5) * pow(max(dot(m, h), 0.0), 30.0); } if (part == 8) { o = vec3(0.72, 0.86, 1.0) * 0.9; }
	ALBEDO = to_out(min(with_beams(airy(to_screen(o), dist), CAMERA_POSITION_WORLD, at), vec3(1.0)));
}
