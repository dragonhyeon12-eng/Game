shader_type spatial;
// The water in the third stage: black further down, and on top whatever light there is, pulled into threads.
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/around.gdshaderinc"
#include "res://shaders/planar.gdshaderinc"
#include "res://shaders/panels.gdshaderinc"
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform sampler2D caustic : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform vec3 tint = vec3(0.05, 0.16, 0.16);            // what it's like to look into
uniform vec3 now = vec3(1.0);                          // how much light there is over it now
uniform float body = 0.55;                             // how much of the bottom it hides
uniform float swell_ = 0.30;                           // how rough it is
uniform float rush = 0.0;                              // how much it's moving
uniform float mirrored = 0.0;                          // 1: shows the picture of the room it's in
uniform float grid = 0.0;                              // 1: there's the endless ceiling over it
uniform float over = 8.6;                              // how high that is
uniform vec3 off = vec3(0.10, 0.13, 0.14);             // and what the ceiling's like between the lamps
uniform vec4 lamps_[6];                                // lamps that shine in it: where, how strong
uniform vec3 lamps_c = vec3(1.0);
uniform int lamps_n = 0;
uniform sampler2D views : filter_linear_mipmap, repeat_disable, hint_default_transparent;          // the head, from eight sides (tools/bake/colossus.py)
uniform vec4 head = vec4(0.0);                         // where it stands, which way it's turned
uniform float head_size = 0.0;
uniform float head_lit = 1.0;
uniform vec4 door = vec4(0.0, 0.0, 1.0, 0.0);          // the way through to the big one: from and to along x, how far in they mix; w: 1 if the water's one there
uniform float sheen = 1.0;                             // how much of the lamp in your hand it gives back
uniform vec3 door_now = vec3(1.0);                     // and what that one's like
uniform vec3 door_tint = vec3(0.02);
uniform float door_body = 0.9;
uniform float door_swell = 0.3;
uniform vec4 pull = vec4(0.0);                         // where it's going down: x, z, how wide, how strongly
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD; float dist = length(to); vec3 v = to / max(dist, 0.001); vec2 p = at.xz; float s = 1.0 + rush * 1.6, down = 0.0; vec2 round_ = vec2(0.0);
	if (pull.w > 0.0) { vec2 o = p - pull.xy; float r = length(o); float k = pull.w * smoothstep(pull.z, 0.0, r); float a = k * 5.0 * (1.0 + TIME * 0.0); p = pull.xy + vec2(o.x * cos(a) - o.y * sin(a), o.x * sin(a) + o.y * cos(a)); down = k; round_ = -o / max(r, 0.05) * k * k * 2.4; }
	vec2 a = texture(ripples, p * 0.31 + vec2(TIME * 0.017, TIME * 0.012) * s).rg - 0.5, b = texture(ripples, p.yx * 0.19 - vec2(TIME * 0.011, TIME * 0.016) * s).rg - 0.5, c = texture(ripples, p * 1.15 + vec2(-TIME * 0.035, TIME * 0.026) * s).rg - 0.5, l = texture(ripples, p * 0.061 + vec2(TIME * 0.0075, -TIME * 0.0060) * s).rg - 0.5;
	float one = grid; if (door.w > 0.0) { one = 1.0 - smoothstep(0.0, door.z, length(vec2(max(max(door.x - at.x, at.x - door.y), 0.0), at.z))); }
	vec3 now_ = now, tint_ = tint; float body_ = body, rough = swell_; if (grid < 0.5 && one > 0.0) { now_ = mix(now, door_now, one); tint_ = mix(tint, door_tint, one); body_ = mix(body, door_body, one); rough = mix(swell_, door_swell, one); }
	vec2 w = (a + b.yx + c * 0.45 + l * 1.25) * rough * (1.0 + rush * 1.3); w = w / (1.0 + dist * 0.010) + wake(at.xz) * 0.9; vec3 n = normalize(vec3(w.x + round_.x, 1.0, w.y + round_.y)); if (v.y > 0.0) { n = -n; }
	float nv = clamp(-dot(v, n), 0.0, 1.0), f = 0.022 + 0.978 * pow(1.0 - nv, 5.0); vec3 r = reflect(v, n); r.y = abs(r.y); vec3 seen = haze.rgb * 0.9;
	if (mirrored > 0.5) { seen = seen_from(at, r, 0.4 + min(dist * 0.03, 1.6)); float br = max(seen.r, max(seen.g, seen.b)); seen *= (1.0 + 0.9 * smoothstep(0.75, 1.0, br)); seen *= now; }
	if (one > 0.002) {
		vec3 room = seen;
		float t = (over - at.y) / max(r.y, 0.02); vec2 q = at.xz + r.xz * t; vec2 px = min(fwidth(q), vec2(9.0)) * 0.8 + t * 0.012; float me = panels(q, px); seen = mix(off * now_, lamp_c * 1.35, me); seen = mix(seen, haze.rgb, 1.0 - exp(-(t + dist) * haze.a * 0.8));
		if (head_size > 0.0) {                          // the head stands in it upside down
			vec2 h = head.xz - CAMERA_POSITION_WORLD.xz; float far = max(length(h), 0.1); h /= far; float go = dot(head.xz - at.xz, h) / max(dot(r.xz, h), 0.02); vec3 hit = at + r * go; vec2 u = vec2(dot(hit.xz - head.xz, vec2(-h.y, h.x)), hit.y - head.y) / head_size;
			if (go > 0.0 && abs(u.x) < 0.5 && u.y < 1.08) { float turn = (atan(-h.x, -h.y) - head.w) / 6.28318 * 8.0; float k = mod(floor(turn + 0.5), 8.0); vec4 m = textureLod(views, vec2((k + clamp(u.x + 0.5, 0.01, 0.99)) / 8.0, 1.0 - (u.y + 0.45) / 1.53), clamp(log2(1.0 + go * 0.12), 0.0, 3.0)); seen = mix(seen, mix(to_out(m.rgb / max(m.a, 0.01)) * head_lit, haze.rgb, 1.0 - exp(-far * haze.a)), m.a); }
		}
		seen = mix(room, seen, one);
	}
	if (planar > 0.5 && v.y < 0.0) { seen = from_under(seen, n, SCREEN_UV, VIEW_MATRIX, 0.0); }
	vec3 glint = vec3(0.0), dn = fwidth(n); float blur = min(dot(dn, dn), 0.25) * 0.5, e1 = 900.0 / (1.0 + 900.0 * blur), e2 = 90.0 / (1.0 + 90.0 * blur), e3 = 420.0 / (1.0 + 420.0 * blur);          // (what's smaller than a dot is spread over it: no sparks)
	for (int i = 0; i < lamps_n; i++) { vec3 o = lamps_[i].xyz - at; float d = length(o); float g = max(dot(r, o / d), 0.0); glint += lamps_c * lamps_[i].w * (pow(g, e1) * 2.4 * e1 / 900.0 + pow(g, e2) * 0.22 * e2 / 90.0) / (1.0 + d * 0.05); }
	glint += TORCH * (torch_glint(at, n, e3, CAMERA_POSITION_WORLD) * 0.30 * e3 / 420.0 + torch_glint(at, n, 40.0, CAMERA_POSITION_WORLD) * 0.05);
	if (torch.w > 0.0) {                               // your lamp lies on it: every wave that leans your way has some
		vec3 o = at - torch.xyz; float d = max(length(o), 0.05), e = acos(clamp(dot(o / d, torch_way.xyz), -1.0, 1.0)); float lean = dot(w, -v.xz) * 2.6 / max(rough, 0.24) * 0.3, fl = max(0.26 + lean * 0.95, 0.0); fl *= fl; fl = fl / (0.75 + fl); fl *= fl;
		float lit = torch.w * (exp(-e * e * 26.0) + 0.22 * smoothstep(0.62, 0.30, e)) * (0.035 + fl * 3.4 * sheen * mix(0.45, 1.0, smoothstep(0.10, 0.30, rough))) / (1.0 + d * 0.10 + d * d * 0.006); glint += TORCH * (lit / (1.0 + lit * 0.9));          // (never quite white)
	}
	if (gaze.w > 0.0) {                                // and so does what's looking for you
		vec3 o = gaze.xyz - at; float d = max(length(o), 0.05), k = gaze_at(at, 0.15); vec2 to_it = normalize(o.xz + 0.001); float fl = max(0.24 + dot(w, to_it - v.xz * 0.6) * 0.9 / max(rough, 0.24) * 0.3 * 2.4, 0.0); fl *= fl;
		glint += GAZE * (gaze.w * k * (0.085 + 0.75 * fl) / (0.75 + d * 0.09)); glint += GAZE * (gaze.w * (pow(max(dot(r, o / d), 0.0), e2) * 0.30 * e2 / 90.0) / (1.0 + d * 0.05));
	}
	glint += ember_glint(at, n, e3, CAMERA_POSITION_WORLD) * 0.6;
	float net = min(texture(caustic, at.xz * 0.21 + a * 0.10 + vec2(TIME * 0.012, TIME * 0.009)).r, texture(caustic, at.zx * 0.17 - vec2(TIME * 0.011, -TIME * 0.010)).r);
	vec3 of_it = tint_ * (now_ * (0.9 + net * 1.6) + torchlit(at, vec3(0.0, 1.0, 0.0)) * 0.55); of_it *= 1.0 - 0.75 * down; float some = 1.0 - pow(1.0 - body_, 1.0 / max(nv, 0.28));
	float al = f + some * (1.0 - f); vec3 col = (seen * f + of_it * some * (1.0 - f)) / max(al, 0.001); float g = max(glint.r, max(glint.g, glint.b)); col = mix(col, vec3(1.0), 0.0) + glint / max(al, 0.25); al = clamp(al + g, 0.0, 1.0);
	if (v.y > 0.0) { col = mix(tint_ * now_ * 1.6 + torchlit(at, v) * tint_, lamp_c * now_, 0.12 + pow(max(v.y, 0.0), 3.0) * 0.25); al = 0.92; }          // (from underneath)
	ALBEDO = to_out(min(airy_to(col, to, dist), vec3(1.0))); ALPHA = al;
}
