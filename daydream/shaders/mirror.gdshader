shader_type spatial;
// Still water, and polished floors: what the surface shows of the room, from a picture taken all round from the middle of it,
// bent to fit the room's walls (so it lines up with them wherever you stand). What's under it shows through.
render_mode unshaded, shadows_disabled, cull_disabled, world_vertex_coords, blend_mix, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/around.gdshaderinc"
#include "res://shaders/planar.gdshaderinc"
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/water.gdshaderinc"

uniform vec3 tint = vec3(0.55, 0.78, 0.74);
uniform float body = 0.30;                             // how much of its own colour, looking straight down
uniform float shine = 1.0;
uniform float rough = 0.0;                             // blur, in mip levels
uniform float depth = 0.0;                             // metres of water under it (0: it isn't water, it's a floor)
uniform float milk = 0.0;                              // how much the water itself lights up where the sun goes into it
uniform float late = 0.55;                             // how bright its own colour is in the evening
uniform vec4 slots = vec4(0.0);                        // slots of light down both sides: where the first one is, how far apart, half a slot's width, its height
uniform float slot_many = 0.0;
uniform vec3 slot_day = vec3(1.0, 0.985, 0.95);
uniform vec3 slot_late = vec3(0.40, 0.42, 0.68);
varying vec3 at;

void vertex() { at = VERTEX; }

void fragment() {
	vec3 v = normalize(at - CAMERA_POSITION_WORLD);
	vec3 n = vec3(0.0, 1.0, 0.0);
	if (waves > 0.0) {
		vec2 a = texture(ripples, at.xz * wave_scale + vec2(TIME * 0.013, TIME * 0.009)).rg - 0.5;
		vec2 b = texture(ripples, at.zx * wave_scale * 0.6 - vec2(TIME * 0.008, TIME * 0.014)).rg - 0.5;
		vec2 d = texture(ripples, at.xz * wave_scale * 3.1 + vec2(-TIME * 0.021, TIME * 0.017)).rg - 0.5;
		n = normalize(vec3((a.x + b.y + d.x * 0.35) * waves, 1.0, (a.y + b.x + d.y * 0.35) * waves));
	}
	if (depth > 0.0) { vec2 w = wake(at.xz); n = normalize(n + vec3(w.x, 0.0, w.y) * 0.9); }
	vec3 r = reflect(v, n); r.y = abs(r.y) + 0.001;
	vec3 seen = from_under(seen_from(at, r, rough), n, SCREEN_UV, VIEW_MATRIX, rough * 0.0035);
	if (slot_many > 0.0 && planar < 0.5) {                              // (worked out, not looked up: long bright streaks need sharp edges)
		float x = r.x < 0.0 ? room_min.x : room_max.x; float t = (x - at.x) / (abs(r.x) < 1e-4 ? 1e-4 : r.x); vec3 h = at + r * t;
		float k = clamp(floor((slots.x - h.z) / slots.y + 0.5), 0.0, slot_many - 1.0); vec2 q = vec2(abs(h.z - (slots.x - k * slots.y)), h.y - (slots.w - slots.z));
		float o = (q.y > 0.0 ? length(q) : q.x) - slots.z; float s = 0.02 + t * 0.012; seen = mix(seen, mix(slot_day, slot_late, dusk), (1.0 - smoothstep(-s, s, o)) * step(0.0, h.y));
	}
	if (waves > 0.0) {                                 // the sun, broken up on the ripples
		vec3 s = the_sun(); seen += beam.rgb * pow(max(dot(r, s), 0.0), 420.0) * 1.6 * in_sun(at, s) * (1.0 - dusk);
	}
	float nv = clamp(dot(-v, n), 0.0, 1.0); float f = clamp((0.03 + 0.97 * pow(1.0 - nv, 3.2)) * shine, 0.0, 1.0); float thick_ = 1.0;
	if (depth > 0.0) {                                 // water: 2% straight down, everything at a glance, as real water has it
		f = 0.02 + 0.98 * pow(1.0 - nv, 5.0);
		thick_ = (1.0 - exp(-depth / sqrt(1.0 - (1.0 - nv * nv) * 0.565) * 0.42)) / (1.0 - exp(-depth * 0.42));      // the light bends going in: that's how much water it crosses
	}
	float in_it = milk > 0.0 ? milk * in_sun(at, the_sun()) * mix(1.0, beam_late, dusk) : 0.0; float b = min(body * thick_ + in_it * 0.45, 0.95);
	float al = f + b * (1.0 - f);
	vec3 c = (seen * f + mix(tint, vec3(0.90, 1.0, 0.97), min(in_it, 1.0)) * b * (1.0 - f) * mix(1.0, late, dusk)) / max(al, 0.001);
	vec3 to = at - CAMERA_POSITION_WORLD; ALBEDO = to_out(min(in_air(with_beams(c, CAMERA_POSITION_WORLD, at), to, length(to)), vec3(1.0)));
	ALPHA = al;
}
