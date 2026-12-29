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
uniform float beam_late = 1.0;                         // how much is left of it in the evening
uniform vec3 sun_day = vec3(0.0, 1.0, 0.0);            // toward it
uniform vec3 sun_late = vec3(0.0, 1.0, 0.0);
uniform float trees = 0.0;                             // how dark the passing trees make it
global uniform float gone;                             // metres the train's come

vec3 the_sun() { return normalize(mix(sun_day, sun_late, dusk)); }

// Follow the sunlight back from `p` to the wall: where it came through, and how far back that is.
vec3 way_in(vec3 p, vec3 s) { float t = (pane.w - dot(pane.xyz, p)) / dot(pane.xyz, s); vec3 q = p + s * t; return vec3(dot(q, pane_u), dot(q, pane_v), t); }
float passing_trees(vec2 q) { return trees > 0.0 ? 1.0 - trees * (1.0 - textureLod(gobo, vec2((q.x + gone) / 260.0, q.y * 0.18), 0.0).r) : 1.0; }

// Is this spot in the sun? (Softer the further in: the sun is half a degree wide.)
float in_sun_soft(vec3 p, vec3 s, float soft) {
	vec3 q = way_in(p, s); vec2 uv = (q.xy - pane_at.xy) * pane_at.zw; uv.y = 1.0 - uv.y;
	return textureLod(holes, uv, clamp(q.z * 0.35, 0.0, 2.5) + soft).r;
}
float in_sun(vec3 p, vec3 s) { return in_sun_soft(p, s, 0.0) * passing_trees(way_in(p, s).xy); }

vec3 with_beams(vec3 c, vec3 eye, vec3 p, vec2 px) {
	if (beam.a <= 0.0 || fine < 0.5) { return c; }
	vec3 d = p - eye; vec3 e = d + (1.0 - step(vec3(1e-5), abs(d))) * 1e-5; vec3 a = (air_lo - eye) / e, b = (air_hi - eye) / e;
	vec3 n = min(a, b), f = max(a, b); float t0 = max(max(n.x, max(n.y, n.z)), 0.0), t1 = min(min(f.x, min(f.y, f.z)), 1.0);
	if (t1 <= t0) { return c; }
	vec3 s = the_sun(); int many = int(fine * 4.0 + 1.5); float sum = 0.0;
	float j = hash1(floor(px) * 0.731 + fract(floor(TIME * 24.0) * 0.618) * 37.0);             // (starts each line somewhere else: grain, not steps)
	float len = length(d); float soft = clamp(log2((t1 - t0) * len / float(many) * 16.0) * 0.6, 0.0, 3.0);          // (long steps look at a blurrier wall, so they agree)
	for (int i = 0; i < many; i++) { sum += in_sun_soft(eye + d * mix(t0, t1, (float(i) + j) / float(many)), s, soft); }
	if (sum <= 0.0) { return c; }
	sum *= passing_trees(way_in(eye + d * (t0 + t1) * 0.5, s).xy);            // (a tree's shade is wide and soft: once is enough)
	float toward = max(dot(d / max(len, 0.001), s), 0.0);
	float k = 1.0 - exp(-sum / float(many) * (t1 - t0) * len * beam.a * (0.62 + 1.5 * toward * toward * toward) * mix(1.0, beam_late, dusk));
	k = 0.62 * (1.0 - exp(-k / 0.62));                 // (never so thick you can't see through it)
	return c + (1.0 - c * 0.75) * beam.rgb * k;
}
