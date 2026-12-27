// Interior mapping: a room behind a window, with no room there. The line of sight carries on through the glass into an imaginary box
// and whatever side of the box it hits first is what you see, so it shifts as you walk past just as a real room would.
// It's empty space with painted walls: nothing in it can be reached, and seen along the wall the box is all there is.

float in_hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// p: where the sight line meets the glass; d: which way it goes (d.z < 0 is inward); lo, hi: the room's corners; id: any number,
// a different room for each. `lamp`: how lit it is inside (0: by the window only). Comes back as light.
vec3 room_behind(vec3 p, vec3 d, vec3 lo, vec3 hi, float id, float lamp, vec3 lamp_colour) {
	d = mix(d, vec3(1e-4), lessThan(abs(d), vec3(1e-4)));
	vec3 t = (mix(lo, hi, greaterThan(d, vec3(0.0))) - p) / d;
	float k = min(t.x, min(t.y, t.z));
	vec3 h = p + d * k;
	vec3 size = hi - lo;
	float r0 = fract(id * 7.13);
	float r1 = fract(id * 13.71);
	float r2 = fract(id * 29.37);
	vec3 paint = mix(vec3(0.42, 0.40, 0.35), vec3(0.32, 0.36, 0.36), r0) * (0.7 + 0.4 * r1);
	vec3 c = paint;
	float deep = (hi.z - h.z) / size.z;                    // 0 at the window, 1 at the back
	if (k == t.y) {
		vec2 cp = abs(fract(h.xz / vec2(2.0, 1.7)) - 0.5);           // (lit rooms have panels in the ceiling)
		c = d.y > 0.0 ? mix(vec3(0.34, 0.34, 0.32), vec3(1.1), step(cp.x, 0.3) * step(cp.y, 0.1) * step(0.01, lamp)) : mix(vec3(0.16, 0.11, 0.07), vec3(0.2, 0.2, 0.19), step(0.5, r2));
	} else if (k == t.z) {                                  // the back wall: a door left ajar, or a picture
		vec2 q = vec2(h.x - mix(lo.x, hi.x, 0.25 + 0.5 * r1), h.y - lo.y);
		if (abs(q.x) < 0.42 && q.y < 2.05) {
			c = q.x > 0.42 - 0.3 * r2 ? vec3(0.004) : paint * 0.55;
		} else if (abs(q.x - 1.1) < 0.3 && abs(q.y - 1.6) < 0.22) {
			c = vec3(0.1, 0.08, 0.06);
		}
	}
	float above = clamp((h.y - lo.y) / size.y, 0.0, 1.0);
	float shade = min(min(h.x - lo.x, hi.x - h.x), min(h.y - lo.y, hi.y - h.y));
	float light = exp(-deep * 2.4) * 0.8 + 0.06;
	vec3 lit = vec3(light) + lamp_colour * lamp * (0.45 + 0.75 * above);
	c *= lit * (0.55 + 0.45 * smoothstep(0.0, 0.5, max(shade, float(k != t.z) * 0.2)));
	// something standing about a third of the way in: a table, a chair back, a wardrobe
	float zf = hi.z - size.z * (0.35 + 0.3 * r2);
	float kf = (zf - p.z) / d.z;
	if (kf > 0.0 && kf < k) {
		vec3 q = p + d * kf;
		float x = q.x - mix(lo.x, hi.x, 0.3 + 0.4 * r0);
		float y = q.y - lo.y;
		bool there = r1 < 0.45 ? (abs(x) < 0.6 && y < 0.78 && (y > 0.7 || abs(abs(x) - 0.55) < 0.03)) : (r1 < 0.8 ? abs(x) < 0.42 && y < 1.9 * r2 + 0.5 : false);
		// in one room in fifty or so, it's somebody. They aren't doing anything.
		if (r1 > 0.98) {
			there = length(vec2(x * 1.15, y - 1.62)) < 0.115 || (abs(x) < 0.19 - 0.05 * smoothstep(1.2, 1.5, y) && y < 1.46);
		}
		if (there) {
			c = r1 > 0.98 ? vec3(0.006) : vec3(0.07, 0.055, 0.04) * (light + lamp);
		}
	}
	return c;
}

// Curtains or a blind just inside the glass. a: how much of the view they cover; colour in rgb.
vec4 curtain(vec2 q, vec2 size, float id) {
	float kind = fract(id * 3.77);
	float drawn = fract(id * 17.3);
	if (kind < 0.35) {                       // two curtains, drawn so far
		float open = 0.5 - 0.42 * drawn;
		float x = abs(q.x / size.x - 0.5);
		float fold = 0.72 + 0.28 * sin(q.x * 46.0 + sin(q.x * 13.0) * 2.0);
		return vec4(mix(vec3(0.5, 0.46, 0.38), vec3(0.34, 0.26, 0.24), fract(id * 5.1)) * fold, step(open, x));
	}
	if (kind < 0.6) {                        // a blind, let down so far, never quite straight
		float y = 1.0 - q.y / size.y + (q.x / size.x - 0.5) * 0.05 * (drawn - 0.5);
		float w = fwidth(q.y * 22.0);
		float slat = mix(smoothstep(0.1, 0.35, abs(fract(q.y * 22.0) - 0.5) * 2.0), 0.85, clamp(w * 1.5 - 0.3, 0.0, 1.0));
		return vec4(vec3(0.6, 0.59, 0.54) * (0.5 + 0.5 * slat), step(y, drawn * 0.95));
	}
	return vec4(0.0);
}
