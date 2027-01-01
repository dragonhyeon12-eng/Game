// Being under water, for everything that is (the sea at stop 9): the light that comes down through the waves, the shafts it makes on its way, and how
// the water takes what's further off. All of it comes from one picture of real light through real waves (tools/bake/seabed.py), looked up where a ray of
// sun from here would have come in at the surface. So the net on the sand, the shafts and the fish passing through them all agree.
uniform sampler2D caustic : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform float surface = 15.0;                          // how high the waves are
uniform float shafts_on = 1.0;
uniform float thick = 0.030;                           // how soon the water takes what's behind it
uniform vec3 tinge = vec3(1.0);
const vec3 SUNWARD = vec3(0.2404, 0.9014, 0.3606);

// The water itself, if there's nothing in the way.
vec3 water_from(vec3 d) {
	float h = d.y; vec3 c = mix(vec3(0.150, 0.455, 0.640), vec3(0.030, 0.125, 0.270), smoothstep(0.12, -0.80, h)); c = mix(c, vec3(0.300, 0.700, 0.820), smoothstep(-0.06, 0.60, h)); c = mix(c, vec3(0.560, 0.880, 0.930), smoothstep(0.45, 1.0, h));
	float a = max(dot(d, SUNWARD), 0.0); a *= a; return c * tinge + vec3(0.60, 0.85, 0.80) * (a * a * 0.10 + pow(a, 14.0) * 0.16);
}

vec2 came_in(vec3 p) { return p.xz + SUNWARD.xz / SUNWARD.y * (surface - p.y); }
vec2 sway(float k) { return vec2(sin(TIME * 0.23 + k), cos(TIME * 0.19 + k * 1.7)) * 0.12; }

// The net of light on a surface: two of them sliding over each other, and only where both are bright.
float net(vec3 p) {
	vec2 q = came_in(p); vec2 a = q * 0.150 + vec2(TIME * 0.013, TIME * 0.009) + sway(0.0) * 0.4, b = vec2(q.x * 0.8 - q.y * 0.6, q.x * 0.6 + q.y * 0.8) * 0.123 - vec2(TIME * 0.011, -TIME * 0.012) + 0.31;
	return min(texture(caustic, a).r, texture(caustic, b).r) * 1.9 + texture(caustic, a).r * 0.22;
}

// Shafts of sun: how bright the water is at a few places on the way from you to there. Each place asks the same waves, so a shaft stays where it is when you
// move, and goes when the wave that made it has gone.
float shafts(vec3 eye, vec3 d, float far_) {
	if (shafts_on < 0.5) { return 0.0; }
	bool low = fine < 0.5; float sum = 0.0, step_ = low ? 1.88 : 1.37, t = low ? 4.2 : 3.4, wide = 0.55 + 0.9 * textureLod(caustic, came_in(eye + d * min(far_, 14.0)).yx * 0.019 - vec2(TIME * 0.0022, 0.3), 1.0).g;
	for (int i = 0; i < 8; i++) {
		if (t > far_ || low && i > 3) { break; }
		vec3 p = eye + d * t; if (p.y > surface - 0.5) { break; }
		sum += smoothstep(0.26, 0.88, textureLod(caustic, came_in(p) * 0.047 + vec2(TIME * 0.0050, TIME * 0.0034), 1.5).g) * (0.40 + t * 0.050) * exp(-t * 0.034) * smoothstep(-26.0, 4.0, p.y); t *= step_;
	}
	sum = max(sum * (low ? 2.0 : 1.0) - 0.42, 0.0) * wide;
	float a = 0.5 + 0.5 * dot(d, SUNWARD); return sum * (0.42 + 0.95 * a * a) * 0.46;
}

vec3 lit_water(vec3 c, float k) { return c + (vec3(0.90, 1.0, 0.98) - c * 0.55) * vec3(0.66, 0.95, 1.0) * (1.0 - exp(-k)); }

// A colour that far off through it. Red goes first.
vec3 through_water(vec3 c, vec3 eye, vec3 p) {
	vec3 to = p - eye; float l = length(to); vec3 d = to / max(l, 0.001); c *= exp(-l * vec3(0.030, 0.007, 0.004)); float k = 1.0 - exp(-pow(l * thick, 1.5)); return lit_water(mix(c, water_from(d), k), shafts(eye, d, l));
}
