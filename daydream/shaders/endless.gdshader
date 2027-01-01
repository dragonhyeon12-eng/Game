shader_type spatial;
// The ceiling of the hall that doesn't end.
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/stuff.gdshaderinc"
#include "res://shaders/panels.gdshaderinc"
uniform vec3 now = vec3(0.30, 0.36, 0.40);             // what the water sends back up
uniform float ground = 0.0;                            // 1: the floor instead: tiles, and what the water's left on them
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; POSITION = over_water(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), at.y, CAMERA_POSITION_WORLD.y); }
void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD; float dist = length(to); vec2 p = at.xz, w = fwidth(p), c = fract(p / every), e = (abs(c - 0.5)) * every; Made m = loose(14, p * 0.8, texture(grain, p * 0.03).r); vec4 far = texture(grain, p * 0.021), mid = texture(grain, p * 0.13);
	if (ground > 0.5) {
		vec4 q = texture(grain, p * 0.021), r = texture(grain, p * 0.17); vec2 g = abs(fract(p / 0.2 + 0.5) - 0.5) * 0.2, h = max(vec2(0.0042), w * 0.75), l = (1.0 - smoothstep(h - w * 0.5, h + w * 0.8, g)) * 0.0042 / h; l = mix(l, vec2(0.042), clamp(w * 12.0 - 0.6, 0.0, 1.0)); Made t = layer(1, p); vec3 c = to_light(vec3(0.62, 0.68, 0.67)) * mix(vec3(1.0), to_light(t.c * 0.5) / 0.2176, 0.8) * (0.55 + 0.7 * q.g) * (1.0 - 0.85 * max(l.x, l.y)) * (1.0 - 0.6 * smoothstep(0.5, 0.75, q.b * 0.6 + r.g * 0.4));
		vec3 n = vec3(0.0, 1.0, 0.0), v = to / dist; float wet = smoothstep(0.42, 0.56, q.r * 0.7 + r.b * 0.3); vec3 rr = reflect(v, normalize(n + vec3(r.r - 0.5, 0.0, r.b - 0.5) * 0.05 * (1.2 - wet))); float up = (8.6 - at.y) / max(rr.y, 0.02); vec2 u = p + rr.xz * up; float me2 = panels(u, min(fwidth(u), vec2(9.0)) + up * 0.02); float f = 0.03 + 0.97 * pow(1.0 - clamp(-v.y, 0.0, 1.0), 5.0);
		float here = one_of(floor(p / every)) * exp(-dot((fract(p / every) - 0.5) * every, (fract(p / every) - 0.5) * every) * 0.05); c = c * (now * (0.7 + 0.3 * t.open) + lamp_c * here * 0.055 + torchlit(at, n)) * mix(1.0, 0.55, wet); c = to_screen(c) + lamp_c * me2 * f * (0.25 + 0.75 * wet) * 0.8 + TORCH * torch_glint(at, n, 300.0, CAMERA_POSITION_WORLD) * wet * 0.3; ALBEDO = to_out(min(airy_to(c, to, dist), vec3(1.0)));
	} else {
	vec3 base = to_light(vec3(0.66, 0.67, 0.66)) * to_light(m.c * 0.5) / 0.2176 * (0.72 + 0.5 * far.g); base *= 1.0 - 0.55 * smoothstep(0.52, 0.78, far.b * 0.6 + mid.g * 0.4);          // (it's been leaking)
	float me = panels(p, w), on = one_of(floor(p / every)); vec2 q = abs(fract(p / every * 3.0 + 0.5) - 0.5) * every / 3.0; float px = max(w.x, w.y); base *= 1.0 - 0.6 * (1.0 - smoothstep(0.006, 0.012 + px, min(q.x, q.y))) * clamp(0.03 / px, 0.0, 1.0);          // the boards' joints
	float box = max(e.x, e.y), rim = smoothstep(half_ + 0.10 + px, half_ + 0.05, box) * smoothstep(half_ - 0.02, half_ + 0.01, box); base *= 1.0 - 0.45 * rim;
	float near = exp(-max(box - half_, 0.0) * 1.5) * on; vec3 fall = now * (0.55 + 0.45 * m.open) + lamp_c * near * 0.16 + torchlit(at, vec3(0.0, -1.0, 0.0)) * mix(1.0, m.open, 0.7);
	vec3 dead = to_light(vec3(0.50, 0.54, 0.55)) * (now + torchlit(at, vec3(0.0, -1.0, 0.0))) * (0.8 + 0.3 * mid.r); vec3 c3 = to_screen(base * fall); float in_ = step(box, half_); c3 = mix(c3, to_screen(dead), in_); vec2 g = abs(fract(p * 5.0) - 0.5); c3 = mix(c3, lamp_c * (0.96 - 0.10 * smoothstep(0.5, 0.42, max(g.x, g.y)) * smoothstep(0.02, 0.0, px)), clamp(me, 0.0, 1.0));
	ALBEDO = to_out(min(airy_to(c3, to, dist), vec3(1.0)));
	}
}
