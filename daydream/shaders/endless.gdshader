shader_type spatial;
// The ceiling of the hall that doesn't end.
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/stuff.gdshaderinc"
#include "res://shaders/panels.gdshaderinc"
uniform vec3 now = vec3(0.30, 0.36, 0.40);             // what the water sends back up
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD; float dist = length(to); vec2 p = at.xz, w = fwidth(p), c = fract(p / every), e = (abs(c - 0.5)) * every; Made m = loose(14, p * 0.8, texture(grain, p * 0.03).r); vec4 far = texture(grain, p * 0.021), mid = texture(grain, p * 0.13);
	vec3 base = to_light(vec3(0.66, 0.67, 0.66)) * to_light(m.c * 0.5) / 0.2176 * (0.72 + 0.5 * far.g); base *= 1.0 - 0.55 * smoothstep(0.52, 0.78, far.b * 0.6 + mid.g * 0.4);          // (it's been leaking)
	float me = panels(p, w), on = one_of(floor(p / every)); vec2 q = abs(fract(p / every * 3.0 + 0.5) - 0.5) * every / 3.0; float px = max(w.x, w.y); base *= 1.0 - 0.6 * (1.0 - smoothstep(0.006, 0.012 + px, min(q.x, q.y))) * clamp(0.03 / px, 0.0, 1.0);          // the boards' joints
	float box = max(e.x, e.y), rim = smoothstep(half_ + 0.10 + px, half_ + 0.05, box) * smoothstep(half_ - 0.02, half_ + 0.01, box); base *= 1.0 - 0.45 * rim;
	float near = exp(-max(box - half_, 0.0) * 1.5) * on; vec3 fall = now * (0.55 + 0.45 * m.open) + lamp_c * near * 0.16 + torchlit(at, vec3(0.0, -1.0, 0.0)) * mix(1.0, m.open, 0.7);
	vec3 dead = to_light(vec3(0.50, 0.54, 0.55)) * (now + torchlit(at, vec3(0.0, -1.0, 0.0))) * (0.8 + 0.3 * mid.r); vec3 c3 = to_screen(base * fall); float in_ = step(box, half_); c3 = mix(c3, to_screen(dead), in_); vec2 g = abs(fract(p * 5.0) - 0.5); c3 = mix(c3, lamp_c * (0.96 - 0.10 * smoothstep(0.5, 0.42, max(g.x, g.y)) * smoothstep(0.02, 0.0, px)), clamp(me, 0.0, 1.0));
	ALBEDO = to_out(min(airy_to(c3, to, dist), vec3(1.0)));
}
