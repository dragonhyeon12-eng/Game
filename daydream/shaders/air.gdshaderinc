// Sunlight in the air of a room. The sun gets in where the wall has holes; how much of it hangs in the air between you and a surface is
// added up along the line between them. Nothing is drawn for a beam: every surface behind one knows it's there, so they're right from anywhere.
uniform sampler2D holes : filter_linear_mipmap, repeat_disable, hint_default_black;      // that wall, seen flat (tools/bake/air.py)
uniform sampler2D gobo : filter_linear, repeat_enable, hint_default_white;               // what goes past outside, as shade
uniform vec4 pane = vec4(1.0, 0.0, 0.0, 0.0);          // the wall: which way it faces, and where it is along that
uniform vec3 pane_u = vec3(0.0, 0.0, 1.0);             // along it, and up it
uniform vec3 pane_v = vec3(0.0, 1.0, 0.0);
uniform vec4 pane_at = vec4(0.0, 0.0, 1.0, 1.0);       // where the picture of it starts, 1 / its size
uniform vec3 air_lo = vec3(0.0);                       // the room
uniform vec3 air_hi = vec3(0.0);
uniform vec4 beam = vec4(0.0);                         // colour, thickness of the air
uniform float beam_fade = 0.0;                         // out of doors: how far down from the cloud it takes a beam to come out of it. Metres
uniform float beam_late = 1.0;                         // how much is left of it in the evening
uniform vec3 sun_day = vec3(0.0, 1.0, 0.0);            // toward it
uniform vec3 sun_late = vec3(0.0, 1.0, 0.0);
uniform vec4 open_at[12];                              // the same windows as plain shapes: middle, half sizes. Metres, on the wall
uniform int opens = 0;
uniform float arched = 0.0;                            // 1: round at the top
uniform vec2 thick = vec2(0.0);                        // how far the sun moves across the wall in getting through it
uniform float trees = 0.0;                             // how dark the passing trees make it
global uniform float gone;                             // metres the train's come

vec3 the_sun() { return normalize(mix(sun_day, sun_late, dusk)); }

// Follow the sunlight back from `p` to the wall: where it came through, and how far back that is.
vec3 way_in(vec3 p, vec3 s) { float t = (pane.w - dot(pane.xyz, p)) / dot(pane.xyz, s); vec3 q = p + s * t; return vec3(dot(q, pane_u), dot(q, pane_v), t); }
float passing_trees(vec2 q) { return trees > 0.0 ? 1.0 - trees * (1.0 - textureLod(gobo, vec2((q.x + gone) / 260.0, q.y * 0.18), 0.0).r) : 1.0; }

// Is this spot in the sun? The edge is as soft as the real sun makes it: half a degree wide, so sharp by the window and softer further in.
float in_sun_soft(vec3 p, vec3 s, float soft) {
	vec3 q = way_in(p, s); vec2 uv = (q.xy - pane_at.xy) * pane_at.zw; uv.y = 1.0 - uv.y;
	return textureLod(holes, uv, clamp(q.z * 0.10, 0.0, 1.2) + soft).r;
}
float in_sun(vec3 p, vec3 s) { return in_sun_soft(p, s, 0.0) * passing_trees(way_in(p, s).xy); }

// The part of a line (0..1, from `o` along `d`) that lies inside a window: from, to.
vec2 inside(vec2 o, vec2 d, vec4 w) {
	float r = w.z * arched; vec2 lo = w.xy - w.zw, hi = w.xy + w.zw - vec2(0.0, r);
	vec2 a = (lo - o) / d, b = (hi - o) / d; vec2 n = min(a, b), f = max(a, b); vec2 k = vec2(max(n.x, n.y), min(f.x, f.y));
	if (arched > 0.5) {                                // (and the round part: an arch has no dents, so it's in once and out once)
		vec2 m = o - vec2(w.x, hi.y); float A = dot(d, d), B = dot(m, d), D = B * B - A * (dot(m, m) - r * r);
		if (D > 0.0) { vec2 c = (vec2(-sqrt(D), sqrt(D)) - B) / A; k = k.y > k.x ? vec2(min(k.x, c.x), max(k.y, c.y)) : c; }
	}
	return k;
}

float upto(float x) { return sign(x) * sqrt(1.0 - exp(-1.2732 * x * x)); }          // (the error function, near enough)
vec3 with_beams(vec3 c, vec3 eye, vec3 p) {
	if (beam.a <= 0.0 || fine < 0.5) { return c; }
	vec3 d = p - eye; vec3 e = d + (1.0 - step(vec3(1e-5), abs(d))) * 1e-5; vec3 a = (air_lo - eye) / e, b = (air_hi - eye) / e;
	vec3 n = min(a, b), f = max(a, b); float t0 = max(max(n.x, max(n.y, n.z)), 0.0), t1 = min(min(f.x, min(f.y, f.z)), 1.0);
	if (t1 <= t0) { return c; }
	// Seen from the sun, the line from you to the surface is a straight line across the wall, and the windows are plain shapes on it. So how
	// much of the line is in the sun can be worked out exactly: no steps, no speckle, and edges as sharp as they should be.
	vec3 s = the_sun(); vec2 qa = way_in(eye + d * t0, s).xy, qb = way_in(eye + d * t1, s).xy; vec2 go = qb - qa; go += (1.0 - step(vec2(1e-4), abs(go))) * 1e-4;
	float sum = 0.0, edge = 0.02 + 0.014 * way_in(mix(eye, p, 0.5 * (t0 + t1)), s).z;            // (the sun has a width: a finger's breadth of softness by the window, a hand's further in)
	for (int i = 0; i < opens; i++) {
		if (beam_fade > 0.0) {                            // out of doors: a cloud's holes have no edges. Thickest in the middle, and added up exactly all the same
			vec2 A = (qa - open_at[i].xy) / open_at[i].zw * 1.15, B = go / open_at[i].zw * 1.15; float a = dot(B, B) + 1e-5, b = dot(A, B), g = exp(b * b / a - dot(A, A)); if (g < 0.01) { continue; }
			float r = sqrt(a), m = clamp(-b / a, 0.0, 1.0); sum += 0.8862 / r * g * (upto(r + b / r) - upto(b / r)) * smoothstep(0.0, beam_fade, air_hi.y - (eye.y + d.y * mix(t0, t1, m))); continue;
		}
		vec2 k = inside(qa, go, open_at[i]);
		if (thick.x != 0.0) { vec2 o = inside(qa - thick, go, open_at[i]); k = vec2(max(k.x, o.x), min(k.y, o.y)); }
		k = clamp(k, 0.0, 1.0); if (k.y <= k.x) { continue; }
		vec2 m = open_at[i].zw - abs(qa + go * (k.x + k.y) * 0.5 - open_at[i].xy); float part = (k.y - k.x) * smoothstep(0.0, edge, min(m.x, m.y));
		sum += part;
	}
	if (sum <= 0.0) { return c; }
	{ vec3 q = eye + d * (0.5 * (t0 + t1)); float off = 0.24 * smoothstep(26.0, 5.0, length(q - eye)); sum *= 1.0 + off * sin(q.x * 1.3 + q.y * 1.7 + TIME * 0.13 + 1.5 * sin(q.z * 0.9 - TIME * 0.08)) * sin(q.z * 1.5 - q.y * 0.9 + TIME * 0.10 + 1.2 * sin(q.x * 0.7 + TIME * 0.06)); }          // (the dust in it hangs in banks, and they drift)
	sum *= passing_trees(mix(qa, qb, 0.5));            // (a tree's shade is wide and soft: once is enough)
	float len = length(d); float toward = max(dot(d / max(len, 0.001), s), 0.0);
	float k = sum * (t1 - t0) * len * beam.a * (0.50 + 1.9 * toward * toward * toward) * mix(1.0, beam_late, dusk);
	k = 0.66 * (1.0 - exp(-k / 0.66));                 // (never so thick you can't see through it)
	return c + (1.0 - c * 0.70) * beam.rgb * k;
}

// How much of the sun gets to this spot, by the plain shapes of the windows alone.
float through(vec3 p) {
	if (opens == 0) { return 0.0; }
	vec3 q = way_in(p, the_sun()); if (q.z < 0.0) { return 0.0; } float a = 0.0, e = 0.02 + 0.02 * q.z;
	for (int i = 0; i < opens; i++) { vec2 m = open_at[i].zw - abs(q.xy - open_at[i].xy); a = max(a, smoothstep(-e, e, min(m.x, m.y))); }
	return a;
}
