// What every surface here shares. The pictures already hold their light (Blender, tools/bake), in screen colours, so nothing is lit here.
// `haze` is the far colour of the air.
global uniform vec4 haze;         // rgb, 1 / distance
global uniform float dusk;        // 0 day .. 1 evening
global uniform float fine;        // the picture quality: 0 LOW .. 3 ULTRA
global uniform float cloudy;      // how dark a cloud's shadow is out here (0: indoors)
global uniform vec4 sunny;        // toward the sun; w: how much the air shines round it
global uniform vec4 torch;        // the lamp in your hand (the third stage): where it is; w: how bright, 0 if you haven't got one
global uniform vec4 torch_way;    // where it points; w: how much of a place's own light has gone, 0..1

// The street lamps of the second dark map: the eight nearest you, each where it is and how much it's on. (None: streets is 0.)
global uniform mat4 street_a;
global uniform mat4 street_b;
global uniform float streets;
global uniform vec3 street_tint;  // what colour they are
global uniform vec4 bolt;         // lightning (the third dark map): where from; w: how bright, just now
global uniform vec4 passing;      // a train going by (the last dark map): its lit windows, from x to x, how high up and along which z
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

// What the lamp puts here: hot in the middle, a ring round that, a soft edge, and a little spilt to the sides. (Light, not screen colours.)
const vec3 TORCH = vec3(1.0, 0.90, 0.74);
vec3 torchlit(vec3 at, vec3 n) {
	if (torch.w <= 0.0) { return vec3(0.0); }
	vec3 o = at - torch.xyz; float d = max(length(o), 0.05); o /= d; float r = acos(clamp(dot(o, torch_way.xyz), -1.0, 1.0));
	float b = 1.25 * exp(-r * r * 46.0) + 0.50 * smoothstep(0.62, 0.34, r) + 0.12 * exp(-(r - 0.40) * (r - 0.40) * 420.0) + 0.030; float e = d * 0.17;
	return TORCH * (torch.w * b * (0.18 + 0.82 * max(-dot(n, o), 0.0)) / (0.30 + d * 0.10 + e * e));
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
	return torch_air(mix(c, mix(haze.rgb, vec3(1.0, 0.96, 0.88), a * a * sunny.w), k), to, dist);
}

// The shadows of clouds, going over slowly. What a lit colour is multiplied by.
vec3 clouded(vec2 p) {
	if (cloudy <= 0.0) { return vec3(1.0); }
	p += vec2(TIME * 1.5, TIME * 0.7);
	float s = sin(p.x * 0.041 + 1.7 * sin(p.y * 0.023)) * sin(p.y * 0.037 + 1.3 * sin(p.x * 0.029 + 2.0)) + 0.16 * sin(p.x * 0.17 + p.y * 0.09) * sin(p.y * 0.21 - p.x * 0.05);
	return mix(vec3(1.0), vec3(0.68, 0.75, 0.86), smoothstep(0.16, 0.52, s) * cloudy);
}

float hash1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
