// What every surface here shares. The pictures already hold their light (Blender, tools/bake), in screen colours, so nothing is lit here.
// `haze` is the far colour of the air.
global uniform vec4 haze;         // rgb, 1 / distance
global uniform float dusk;        // 0 day .. 1 evening
global uniform float fine;        // the picture quality: 0 LOW .. 3 ULTRA
global uniform float cloudy;      // how dark a cloud's shadow is out here (0: indoors)
global uniform vec4 sunny;        // toward the sun; w: how much the air shines round it
global uniform vec4 torch;        // the lamp in your hand (the third stage): where it is; w: how bright, 0 if you haven't got one
global uniform vec4 thrown;        // the lamp on water: how high the water is; y: how much of the light comes back up off it
global uniform vec4 torch_way;    // where it points; w: how much of a place's own light has gone, 0..1

// The street lamps of the second dark map: the eight nearest you, each where it is and how much it's on. (None: streets is 0.)
global uniform mat4 street_a;
global uniform mat4 street_b;
global uniform float streets;
global uniform vec3 street_tint;  // what colour they are
global uniform vec4 bolt;         // lightning (the third dark map): where from; w: how bright, just now
global uniform vec4 passing;      // a train going by (the last dark map): its lit windows, from x to x, how high up and along which z
// The air itself (scripts/vapour.gd): mist with every lamp near you in it, added up beforehand along every way you can look (shaders/vapour.gdshader).
global uniform sampler2D air_map : filter_linear, repeat_disable;
global uniform vec4 air_on;       // x: 1 if there is any; y, z: where the first sheet ends, sheets to a doubling; w: how fine the picture is, 1 / its dots across
global uniform mat4 air_eye;      // across, up, ahead (w: nothing yet)
global uniform vec4 wake_at;      // the water round your feet: from where (x, z), 1 / how many metres of it; w: 1 if anything's moving in it
global uniform mat4 ember_at;     // small lights nobody's worked out beforehand (candles, lanterns, signs that come on): the four nearest, and how far each reaches
global uniform mat4 ember_c;      // what colour, and how bright just now
global uniform float embers;
// What's hunting you (scripts/crawler.gd): it only sees where its own eyes shine, so this is as exact as it's fair to be.
global uniform vec4 gaze;         // where its eyes are; w: how bright, 0: there isn't one
global uniform vec4 gaze_way;     // which way they look; w: how far they reach
global uniform mat4 gaze_a;       // how far their light gets, thirty-two ways from its left to its right: behind a pillar it's dark
global uniform mat4 gaze_b;
vec3 opened(vec3 c) { c = min(c, vec3(1.0)); c *= c; return c / (1.0 - 0.86 * c); }          // screen colour to light as the camera has it (lens.gdshader), and back
vec3 shut(vec3 l) { return sqrt(l / (1.0 + 0.86 * l)); }
vec3 in_air(vec3 c, vec3 to, float dist) {
	if (air_on.x < 0.5) { return c; }
	vec3 q = vec3(dot(air_eye[0].xyz, to), dot(air_eye[1].xyz, to), dot(air_eye[2].xyz, to)); vec2 p = clamp(q.xy / max(q.z, 0.001) * 0.5 + 0.5, vec2(2.0, 3.2) * air_on.w, 1.0 - vec2(2.0, 3.2) * air_on.w);
	float s = clamp(log2(max(dist, 0.01) / air_on.y) * air_on.z, -1.0, 15.0), k = floor(s), t = s - k; vec2 u = vec2(0.25, 0.15625);
	vec4 a = k < 0.0 ? vec4(0.0, 0.0, 0.0, 1.0) : textureLod(air_map, (vec2(mod(k, 4.0), floor(k / 4.0)) + p) * u, 0.0); k = min(k + 1.0, 15.0); vec4 b = textureLod(air_map, (vec2(mod(k, 4.0), floor(k / 4.0)) + p) * u, 0.0);
	if (s <= 0.0) { t = clamp(dist / air_on.y, 0.0, 1.0); a = vec4(0.0, 0.0, 0.0, 1.0); b = textureLod(air_map, p * u, 0.0); }
	a = mix(a, b, t); return shut(opened(c) * a.a + opened(a.rgb));
}
// The second eye, under the water (scripts/upside.gd): x: where the water is; y: 1 if it's looking. What's under there would be in its way, so what it sees
// starts exactly at the water instead of at its nose: that only takes putting how far off things are in another way. Everybody has to, or they'd be out of order.
global uniform vec2 doubled;
vec4 over_water(mat4 p, vec4 v, float y, float eye) {
	vec4 c = p * v; if (doubled.y < 0.5 || eye > doubled.x) { return c; }
	c.z = (p[3][2] > 0.0 ? 1.0 : -1.0) * (c.w - 0.30 * (y - doubled.x)); return c;
}
// Which way the water slopes where somebody's been walking in it.
vec2 wake(vec2 p) {
	if (wake_at.w < 0.5) { return vec2(0.0); }
	vec2 u = (p - wake_at.xy) * wake_at.z; vec2 e = smoothstep(vec2(0.0), vec2(0.08), min(u, 1.0 - u)); if (e.x * e.y <= 0.0) { return vec2(0.0); }
	return (textureLod(air_map, vec2(u.x * 0.375, 0.625 + u.y * 0.375), 0.0).rg - 0.50196) * (2.0 * e.x * e.y);
}
// What the small lights put on something facing n.
vec3 ember_lit(vec3 at, vec3 n) {
	if (embers < 0.5) { return vec3(0.0); }
	vec3 l = vec3(0.0); for (int i = 0; i < 4; i++) { vec3 o = ember_at[i].xyz - at; float d2 = dot(o, o), w = clamp(1.0 - d2 / (ember_at[i].w * ember_at[i].w + 0.001), 0.0, 1.0); l += ember_c[i].rgb * (w * w / (0.06 + d2) * (0.25 + 0.75 * max(dot(n, o) / sqrt(d2 + 0.0001), 0.0))); }
	return l;
}
// The same, in something wet or smooth.
vec3 ember_glint(vec3 at, vec3 n, float e, vec3 eye) {
	if (embers < 0.5) { return vec3(0.0); }
	vec3 l = vec3(0.0), v = normalize(eye - at); for (int i = 0; i < 4; i++) { vec3 o = ember_at[i].xyz - at; float d2 = dot(o, o); l += ember_c[i].rgb * (pow(max(dot(n, normalize(o / sqrt(d2 + 0.0001) + v)), 0.0), e) / (0.25 + d2 * 0.25)); }
	return l * min(e * 0.03, 6.0);
}
// How much of what that whole line would light here, if it were lit from end to end, comes from the bit of it with the train on.
float by_train(vec3 at) {
	vec2 way = passing.w > -4.0 ? vec2(-56.0, 30.0) : vec2(22.0, 150.0); vec2 o = vec2(passing.z - at.y, passing.w - at.z); float h = max(dot(o, o), 0.6);
	vec4 u = vec4(passing.xy, way) - at.x; u /= sqrt(h + u * u); return clamp((min(u.y, u.w) - max(u.x, u.z)) / max(u.w - u.z, 0.02), 0.0, 1.0);
}
#define SODIUM street_tint
// The night sky, with whatever it's doing.
vec3 night_sky(vec3 n) { return vec3(0.030, 0.038, 0.054) + vec3(0.088, 0.112, 0.160) * max(dot(n, vec3(0.392, 0.588, 0.707)), 0.0) + vec3(0.62, 0.74, 1.0) * (bolt.w * (0.10 + 0.55 * max(dot(n, bolt.xyz), 0.0))); }
const float STREET = 27.0;        // how bright one is, a metre under it
// x: what they put on something facing n; y: how much of what they'd put here if they were all on is there
vec2 street_from(mat4 m, vec3 at, vec3 n, vec3 s, out vec3 sum) {
	for (int i = 0; i < 4; i++) { vec4 q = m[i]; vec3 o = q.xyz - at; float d2 = dot(o, o) + 0.05; float a = max(o.y, 0.0) / (d2 * sqrt(d2)); s += vec3(a * max(dot(n, o), 0.0) / sqrt(d2) * q.w, a * q.w, a); }
	sum = s; return vec2(s.x * STREET, (s.y + 0.00004) / (s.z + 0.00004));
}
vec2 street(vec3 at, vec3 n) { vec3 s; street_from(street_a, at, n, vec3(0.0), s); return street_from(street_b, at, n, s, s); }
vec2 street_near(vec3 at, vec3 n) { vec3 s; return street_from(street_a, at, n, vec3(0.0), s); }          // (only the nearest four)
// The light that was worked out here with all of them on, as it is now. many: there are a lot of this one, so all that was worked out is how much of the night sky it sees.
vec3 by_street(vec3 fall, vec3 at, vec3 n, float many) {
	if (streets < 0.5) { return fall; }
	vec2 s = street(at, n); return many > 0.5 ? fall * night_sky(n) + SODIUM * s.x * smoothstep(0.0, 0.55, fall.g) : fall * mix(0.05, 1.0, s.y);
}
// Theirs, in something wet or smooth.
float street_glint(vec3 at, vec3 n, float e, vec3 eye) {
	float g = 0.0; vec3 v = normalize(eye - at); for (int i = 0; i < 4; i++) { vec4 q = street_a[i]; vec3 o = q.xyz - at; float d2 = dot(o, o); o /= sqrt(d2); g += q.w * pow(max(dot(n, normalize(o + v)), 0.0), e) * max(o.y, 0.0) / (1.0 + d2 * 0.006); }
	return g * min(e * 0.05, 8.0);
}

// How much of that light gets here. (scripts/crawler.gd asks the same question, of you.)
const vec3 GAZE = vec3(1.0, 0.69, 0.15);
const float GAZE_WIDE = 0.62;
float gaze_at(vec3 at, float soft) {
	vec3 o = at - gaze.xyz; float d = max(length(o), 0.05), r = acos(clamp(dot(o / d, gaze_way.xyz), -1.0, 1.0)); if (r > 0.60 || d > gaze_way.w) { return 0.0; }
	vec2 f = normalize(gaze_way.xz + vec2(0.0001, 0.0)); float h = length(o.xz), u = clamp(atan(f.x * o.z - f.y * o.x, dot(f, o.xz)) / GAZE_WIDE * 0.5 + 0.5, 0.0, 1.0) * 31.0; int i = int(min(u, 30.0)), k = i + 1;
	float a = i < 16 ? gaze_a[i / 4][i % 4] : gaze_b[(i - 16) / 4][i % 4], b = k < 16 ? gaze_a[k / 4][k % 4] : gaze_b[(k - 16) / 4][k % 4];
	return mix(smoothstep(a + 0.30 + soft, a + 0.30 - soft, h), smoothstep(b + 0.30 + soft, b + 0.30 - soft, h), u - float(i)) * (0.75 * smoothstep(0.50, 0.24, r) + 0.55 * exp(-r * r * 22.0)) * smoothstep(gaze_way.w, gaze_way.w * 0.55, d);
}
vec3 gazelit(vec3 at, vec3 n) {
	if (gaze.w <= 0.0) { return vec3(0.0); }
	float k = gaze_at(at, 0.15); if (k <= 0.0) { return vec3(0.0); }
	vec3 o = at - gaze.xyz; float d = length(o); return GAZE * (gaze.w * k * (0.25 + 0.75 * max(-dot(n, o / max(d, 0.05)), 0.0)) / (0.55 + d * 0.11 + d * d * 0.006));
}

// What the lamp puts here: hot in the middle, a ring round that, a soft edge, and a little spilt to the sides. (Light, not screen colours.)
const vec3 TORCH = vec3(1.0, 0.90, 0.74);
vec3 torchlit(vec3 at, vec3 n) {
	vec3 theirs = gazelit(at, n); if (torch.w <= 0.0) { return theirs; }
	vec3 o = at - torch.xyz; float d = max(length(o), 0.05); o /= d; float r = acos(clamp(dot(o, torch_way.xyz), -1.0, 1.0));
	float b = 1.05 * exp(-r * r * 34.0) + 0.50 * smoothstep(0.66, 0.26, r) + 0.045 * exp(-(r - 0.42) * (r - 0.42) * 300.0) + 0.030; float e = d * 0.17;
	float back = 0.0;
	if (thrown.y > 0.0 && at.y > thrown.x) {            // what the water throws back up, in moving threads: as if there were another lamp, as far under it as yours is over it
		vec3 s = vec3(torch.x, 2.0 * thrown.x - torch.y, torch.z), q = at - s; float f = max(length(q), 0.05); q /= f; float a = acos(clamp(dot(q, vec3(torch_way.x, -torch_way.y, torch_way.z)), -1.0, 1.0));
		vec2 p = s.xz + q.xz * ((thrown.x - s.y) / max(q.y, 0.05)) + (at.xz + at.yy * vec2(0.6, 0.8)) * 0.35; p = p * 3.1 + vec2(sin(p.y * 2.3 + TIME * 0.9), sin(p.x * 2.7 - TIME * 0.8)) * 0.9; float net = (1.0 - abs(sin(p.x + 0.7 * sin(p.y * 1.3 + TIME * 0.7)))) * (1.0 - abs(sin(p.y * 1.1 - 0.8 * sin(p.x * 0.9 - TIME * 0.6)))) ;
		e = f * 0.13; back = thrown.y * exp(-a * a * 9.0) * (0.22 + 3.0 * net * net) * (0.35 + 0.65 * max(-dot(n, q), 0.0)) / (0.40 + f * 0.08 + e * e);
	}
	return theirs + TORCH * (torch.w * (b * (0.18 + 0.82 * max(-dot(n, o), 0.0)) / (0.30 + d * 0.10 + d * d * 0.0289) + back));
}

// Its own shine, coming back to you from something smooth. `e`: how smooth.
float torch_glint(vec3 at, vec3 n, float e, vec3 eye) {
	if (torch.w <= 0.0) { return 0.0; }
	vec3 o = at - torch.xyz; float d = max(length(o), 0.05); o /= d; vec3 v = normalize(at - eye); float r = acos(clamp(dot(o, torch_way.xyz), -1.0, 1.0));
	return torch.w * (exp(-r * r * 40.0) + 0.45 * smoothstep(0.62, 0.34, r)) * pow(max(-dot(n, normalize(o + v)), 0.0), e) * min(e * 0.05, 8.0) / (1.0 + d * d * 0.02);
}

// Something whose light's already in its colour, when most of that light's gone.
vec3 in_dark(vec3 c, vec3 at, vec3 n) {
	if (torch_way.w <= 0.0 && torch.w <= 0.0) { return c; }
	float k = 1.0 - torch_way.w; vec3 all = streets > 0.5 ? night_sky(n) + SODIUM * street_near(at, n).x : vec3(k * k * k); return c * pow(all + torchlit(at, n) * 0.62, vec3(0.4545));
}

// The lamp seen in the air itself.
vec3 torch_air(vec3 c, vec3 to, float dist) {
	if (torch.w <= 0.0) { return c; }
	if (air_on.x > 0.5) { return c; }          // (it's in the mist already)
	float g = max(dot(to, torch_way.xyz) / max(dist, 0.001), 0.0); g = pow(g, 20.0); return c + TORCH * (g * torch.w * 0.030 * (1.0 - exp(-dist * 0.14)));
}

vec3 to_out(vec3 c) {             // screen colour -> what this renderer wants from ALBEDO
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
#endif
}

vec3 airy(vec3 c, float dist) {
	return mix(c, haze.rgb, 1.0 - exp(-dist * haze.a));
}

// The same, knowing which way you're looking: haze is brighter toward the sun, because it's lit from behind.
vec3 airy_to(vec3 c, vec3 to, float dist) {
	float a = max(dot(to, sunny.xyz) / max(dist, 0.001), 0.0); a *= a; float k = 1.0 - exp(-dist * haze.a * (1.0 + a * a * 1.6 * sunny.w));
	return in_air(torch_air(mix(c, mix(haze.rgb, vec3(1.0, 0.96, 0.88), a * a * sunny.w), k), to, dist), to, dist);
}

// The shadows of clouds, going over slowly. What a lit colour is multiplied by.
vec3 clouded(vec2 p) {
	if (cloudy <= 0.0) { return vec3(1.0); }
	p += vec2(TIME * 1.5, TIME * 0.7);
	float s = sin(p.x * 0.041 + 1.7 * sin(p.y * 0.023)) * sin(p.y * 0.037 + 1.3 * sin(p.x * 0.029 + 2.0)) + 0.16 * sin(p.x * 0.17 + p.y * 0.09) * sin(p.y * 0.21 - p.x * 0.05);
	return mix(vec3(1.0), vec3(0.68, 0.75, 0.86), smoothstep(0.16, 0.52, s) * cloudy);
}

float hash1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
