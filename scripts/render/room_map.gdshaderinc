// A plan of the storey you're on, from above (room_map.gd paints it): how far every spot is from a wall, how high its
// floor and ceiling are, what stands on it, and the lamps overhead. Four pictures in one:
//   top left      red: distance to the nearest wall (0..ROOM_REACH m)   green: floor height   blue: ceiling height
//                 alpha: how much furniture shades the floor.   Green 0: nothing known here.
//   top right     the lamps, as they look from below                bottom right   the same, blurred
uniform sampler2D room_map : hint_default_black, filter_linear, repeat_disable;
uniform vec3 room_min = vec3(0.0);        // y: the floor you're on
uniform float room_size = 0.0;            // metres across; 0: no map
const float ROOM_REACH = 1.5;
const float ROOM_STEP = 0.05;             // metres to one step of a height
const float ROOM_PX = 512.0;
const float LAMP_GLARE = 15.0;            // how much brighter a lamp is than the picture can hold

vec4 room_at(vec3 p, vec3 n) {
	if (room_size <= 0.0) {
		return vec4(0.0);
	}
	vec2 q = (p.xz + n.xz * 0.3 - room_min.xz) / room_size;       // (from a wall: 30 cm out into the room)
	vec2 e = min(q, 1.0 - q);
	if (min(e.x, e.y) < 0.002) {
		return vec4(0.0);
	}
	return texture(room_map, q * 0.5);
}

float room_floor(vec4 plan) { return room_min.y + (plan.g * 255.0 - 128.0) * ROOM_STEP; }
float room_ceiling(vec4 plan) { return plan.b > 0.0 ? room_min.y + plan.b * 255.0 * ROOM_STEP : room_min.y + 99.0; }

float falls(float x) {                    // exp(-5x), nearly, for less
	float t = max(1.0 - x * 1.25, 0.0);
	t *= t;
	return t * t;
}

// How open a spot is to the light from all round: less in corners, along the skirting, under furniture. 1 where the
// map doesn't know. `corner`: how close to a wall (1: right at it).
float room_shade(vec4 plan, vec3 p, vec3 n, out float corner) {
	corner = 0.0;
	if (plan.g <= 0.0) {
		return 1.0;
	}
	float h = p.y - room_floor(plan);
	float k = room_ceiling(plan) - p.y;
	float d = plan.r * ROOM_REACH;
	if (h < -0.25 || k < -0.4) {
		return 1.0;                       // another storey
	}
	if (n.y > 0.6 && h < 0.12) {          // the floor
		corner = 1.0 - smoothstep(0.0, 0.4, d);
		return mix(0.5, 1.0, smoothstep(0.0, 0.7, d)) * (1.0 - 0.6 * plan.a);
	}
	if (n.y < -0.6 && k < 0.3) {          // the ceiling
		return mix(0.6, 1.0, smoothstep(0.0, 0.7, d));
	}
	float s = mix(0.62, 1.0, 1.0 - falls(max(h, 0.0)));                          // near the floor
	if (abs(n.y) < 0.6) {
		s *= mix(0.62, 1.0, smoothstep(0.05, 0.29, d));                              // where two walls meet
		if (k < 90.0) {
			s *= mix(0.75, 1.0, 1.0 - falls(max(k, 0.0)));                      // under the ceiling
		}
	}
	return s;
}

// The lamps overhead, seen in a floor: follow the reflected line of sight up to the ceiling and look at what's there. The rougher
// the floor and the longer the line, the more it blurs. Walls in the way hide them (a few steps along the line).
vec3 room_reflection(vec3 p, vec3 n, vec3 to_eye, float rough, float ceil_y) {
	vec3 bent = normalize(mix(vec3(0.0, 1.0, 0.0), n, 0.35));         // (the relief is finer than the plan)
	vec3 r = reflect(-to_eye, bent);
	float top = min(ceil_y - p.y, 9.0);
	if (r.y < 0.02 || room_size <= 0.0) {
		return vec3(0.0);
	}
	float t = top / r.y;
	vec2 to = r.xz * t;
	float far = length(to);
	if (far > 22.0) {
		return vec3(0.0);
	}
	vec2 q = (p.xz + to - room_min.xz) / room_size;
	vec2 e = min(q, 1.0 - q);
	if (min(e.x, e.y) < 0.01) {
		return vec3(0.0);
	}
	q *= 0.5;
	float soft = rough * rough * t * 0.9;            // how wide (in metres) the reflection spreads by the time it's up there
#ifndef LOOK_RICH
	// (LOW: the sharp picture or the blurred one, whichever's nearer)
	vec3 lamp = texture(room_map, q + vec2(0.5, soft > 0.3 ? 0.5 : 0.0)).rgb;
#else
	vec3 lamp = mix(texture(room_map, q + vec2(0.5, 0.0)).rgb, texture(room_map, q + vec2(0.5, 0.5)).rgb, smoothstep(0.03, 0.75, soft));
	// a rough floor smears a lamp toward you, not sideways
	vec2 along = to / room_size * 0.5 * rough * 0.5;
	lamp = lamp * 0.5 + texture(room_map, q + vec2(0.5, 0.5) + along).rgb * 0.25 + texture(room_map, q + vec2(0.5, 0.5) - along).rgb * 0.25;
#endif
	if (max(lamp.r, max(lamp.g, lamp.b)) < 0.004) {
		return vec3(0.0);
	}
	float open = 1.0;
	for (int i = 1; i <= ROOM_STEPS; i++) {
		vec2 s = (p.xz + to * (float(i) / float(ROOM_STEPS + 1)) - room_min.xz) / room_size * 0.5;
		open = min(open, smoothstep(0.02, 0.12, texture(room_map, s).r));
	}
	float nv = clamp(dot(bent, to_eye), 0.0, 1.0);
	float gloss = 1.0 - rough;
	float fresnel = 0.04 + max(gloss - 0.04, 0.0) * pow(1.0 - nv, 5.0);
	return lamp * (fresnel * open * smoothstep(0.66, 0.4, rough) * LAMP_GLARE * smoothstep(22.0, 14.0, far));
}
