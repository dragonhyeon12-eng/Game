shader_type spatial;
// The dummies in the shopping district, after closing. They're the eight from the first station (tools/bake/people.py), in the same clothes, only the skin and the hair
// are moulded now. UV: which part, how much light gets to it; UV2: which limb, and how much it goes with it. The instance's colour is what they've got on;
// INSTANCE_CUSTOM: who they are, which way the head's turned, how they stand, what's missing (1 the head, 2 a forearm, 4 a whole arm).
render_mode unshaded, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/stuff.gdshaderinc"
uniform float dim = 1.0;                                // how much of what's on up there still is
uniform vec3 all_round = vec3(0.016, 0.022, 0.022);    // what there is of light everywhere
varying vec3 tint; varying vec3 n; varying float dist; varying vec3 at; varying vec3 was; varying vec3 what_; varying flat float self;          // (who they are: the very same number all over, or a pattern comes and goes in patches)
 varying float seam;

vec2 bend(vec2 yz, float a) { float c = cos(a), s = sin(a); return vec2(yz.x * c - yz.y * s, yz.x * s + yz.y * c); }
float r_(float a, float b) { return fract(sin(a * 91.17 + b * 37.7) * 4375.85); }

void vertex() { self = INSTANCE_CUSTOM.x;
	vec3 p = VERTEX, q = NORMAL; float me = INSTANCE_CUSTOM.x, way = INSTANCE_CUSTOM.y, how = INSTANCE_CUSTOM.z; int gone = int(INSTANCE_CUSTOM.w + 0.5), limb = int(UV2.x + 0.5), part = int(UV.x + 0.5); float w = UV2.y; vec3 rest = p; seam = 1.0;
	if (limb == 1 || limb == 2) {
		float s = limb == 1 ? 1.0 : -1.0; float hip = s * mix(-0.10, 0.16, r_(how, 1.0)), knee = -0.03 - 0.22 * max(hip, 0.0) * 3.0; float low = smoothstep(0.56, 0.44, p.y); vec2 a = bend(vec2(p.y - 0.50, p.z), knee * low) + vec2(0.50 - 0.91, 0.0); vec2 b = bend(q.yz, knee * low); a = bend(a, hip * w); b = bend(b, hip * w); p.yz = a + vec2(0.91, 0.0); q.yz = b;
	} else if (limb == 3 || limb == 4) {
		float s = limb == 3 ? 1.0 : 2.0; float k = r_(how, 2.0 + s); float sh = k < 0.55 ? mix(-0.10, 0.18, r_(how, 5.0 + s)) : k < 0.85 ? mix(0.35, 0.75, r_(how, 6.0 + s)) : 1.45; float el = k < 0.55 ? 0.22 : k < 0.85 ? mix(0.6, 1.5, r_(how, 7.0 + s)) : 0.16;
		if (part == 0) { seam = smoothstep(0.0, 0.0035, abs(p.y - 0.885)) * smoothstep(0.0, 0.0035, abs(p.y - 1.13)); }
		float low = smoothstep(1.17, 1.09, p.y); if ((gone & 2) != 0 && limb == 4 && w > 0.5 && p.y < 1.12) { p = vec3(p.x, 1.12, p.z); p.xz = mix(p.xz, vec2(0.21 * sign(p.x), -0.01), 0.92); } if ((gone & 4) != 0 && limb == 3) { p = mix(p, vec3(0.175 * sign(p.x), 1.385, 0.0) + (p - vec3(0.175 * sign(p.x), 1.385, 0.0)) * 0.22 * smoothstep(1.26, 1.40, p.y), smoothstep(0.30, 0.72, w)); }
		vec2 a = bend(vec2(p.y - 1.13, p.z), el * low) + vec2(1.13 - 1.40, 0.0); vec2 b = bend(q.yz, el * low); a = bend(a, sh * w); b = bend(b, sh * w); p.yz = a + vec2(1.40, 0.0); q.yz = b;
	}
	if (limb == 0 && p.y > 1.45) {
		if ((gone & 1) != 0 && p.y > 1.52) { p = vec3(0.0, 1.52, 0.0) + (p - vec3(0.0, 1.52, 0.0)) * vec3(0.0); q = vec3(0.0, 1.0, 0.0); }
		float h = smoothstep(1.47, 1.56, p.y); float tip = mix(-0.10, 0.12, r_(how, 11.0)) * h; vec2 a = bend(vec2(p.y - 1.50, p.z), tip); p.yz = a + vec2(1.50, 0.0); q.yz = bend(q.yz, tip); float c = cos(way * h), s = sin(way * h); p.xz = vec2(p.x * c + p.z * s, -p.x * s + p.z * c); q.xz = vec2(q.x * c + q.z * s, -q.x * s + q.z * c);
		if (part == 0) { seam = smoothstep(0.0, 0.003, abs(rest.y - 1.515)); }
	}
	vec3 legs[6] = vec3[](vec3(0.22, 0.27, 0.38), vec3(0.20, 0.20, 0.23), vec3(0.44, 0.48, 0.58), vec3(0.62, 0.55, 0.45), vec3(0.34, 0.31, 0.32), vec3(0.76, 0.73, 0.68)); vec3 shell = mix(vec3(0.90, 0.87, 0.82), vec3(0.80, 0.78, 0.74), r_(me, 2.0));
	vec3 c = COLOR.rgb;
	if (part == 0 || part == 9 || part == 10 || part == 11) { c = shell; } else if (part == 1) { c = shell * 0.90; } else if (part == 3) { c = legs[int(r_(me, 4.0) * 5.99)]; } else if (part == 4) { c = r_(me, 5.0) > 0.5 ? vec3(0.80, 0.79, 0.77) : vec3(0.18, 0.16, 0.16); }
	else if (part == 5 || part == 6 || part == 8) { p = vec3(0.0, 1.2, 0.05); } else if (part == 7) { c = vec3(0.90, 0.89, 0.86); } else if (part == 12) { c = vec3(0.88, 0.87, 0.84); }
	tint = c; VERTEX = p; NORMAL = q; n = normalize(MODEL_NORMAL_MATRIX * q); at = (MODEL_MATRIX * vec4(p, 1.0)).xyz; dist = length(at - CAMERA_POSITION_WORLD); was = rest; what_ = vec3(float(part), UV.y, me); POSITION = over_water(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), at.y, CAMERA_POSITION_WORLD.y);
}

void fragment() {
	int part = int(what_.x + 0.5); vec3 m = normalize(n); float ao = what_.y, me = self; vec3 c = pow(tint, vec3(2.2)); bool cloth = part == 2 || part == 3 || part == 12; float open = 1.0, close = clamp(1.6 - dist * 0.25, 0.0, 1.0);
	vec4 g = texture(grain, vec2(was.x + was.z * 0.7, was.y) * 1.3 + me); float dust = smoothstep(0.25, 0.95, m.y) * (0.45 + 0.75 * g.r);
	if (cloth) {
		if (part == 2) { float kind = r_(me, 9.0); if (kind < 0.13) { c = mix(c, vec3(0.60, 0.57, 0.48), smoothstep(0.42, 0.46, abs(fract(was.y / 0.046) - 0.5) + 0.2) * step(was.y, 1.40) * 0.75); } }
		if (close > 0.0 && fine > 0.5) { Made o = layer(18, vec2(atan(was.x, was.z) * 0.16, was.y)); c *= mix(vec3(1.0), o.c, close); open = mix(1.0, o.open, close * 0.8); }
		c *= 0.62 + 0.30 * g.g; c = mix(c, vec3(0.20, 0.19, 0.17), dust * 0.45);
	} else {                                                // what it's moulded from: scuffed, gone a little yellow, dirty in the joins
		float worn = smoothstep(0.52, 0.80, g.b + 0.25 * g.r); c *= mix(vec3(1.0), vec3(0.86, 0.76, 0.60), 0.35 + 0.4 * g.g); c = mix(c, c * vec3(0.52, 0.46, 0.40), worn * 0.55); c *= mix(0.22, 1.0, seam); c = mix(c, vec3(0.30, 0.28, 0.25), dust * 0.40);
	}
	vec3 eye = CAMERA_POSITION_WORLD, v = normalize(at - eye); float nv = clamp(dot(-v, m), 0.0, 1.0);
	vec2 s = street(at, m); vec3 light = all_round * (0.55 + 0.45 * m.y) * dim + SODIUM * (s.x * 0.9 + 0.012 * s.y); light += torchlit(at, m); float shade = (0.25 + 0.75 * ao) * ao; vec3 o = c * light * shade * open;
	if (!cloth) { float gl = 0.35 + 0.65 * (1.0 - smoothstep(0.52, 0.80, g.b + 0.25 * g.r)); float f = 0.045 + 0.6 * pow(1.0 - nv, 5.0); o += (TORCH * torch_glint(at, m, 46.0, eye) + SODIUM * street_glint(at, m, 40.0, eye)) * f * gl * ao * seam; }
	else { o += c * torchlit(at, m) * pow(1.0 - nv, 3.0) * 0.4; }
	ALBEDO = to_out(min(airy_to(pow(max(o, vec3(0.0)), vec3(0.4545)), at - eye, dist), vec3(1.0)));
}
