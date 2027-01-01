shader_type spatial;
// A tiled wall that goes on down after there's nothing else to see (stop 13). Whatever light gets in from above is soon used up; then there's only yours.
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/stuff.gdshaderinc"
uniform vec3 now = vec3(0.30, 0.36, 0.40);
uniform float top = 0.0;                               // where the water is
varying vec3 at; varying vec3 n; varying vec2 U;
uniform float round_ = 0.0;                            // how wide, if it's a round one
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = MODEL_NORMAL_MATRIX * NORMAL; U = vec2(round_ > 0.0 ? UV.x * 6.2831853 * round_ : abs(NORMAL.x) > 0.5 ? VERTEX.z : VERTEX.x, at.y); POSITION = over_water(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), at.y, CAMERA_POSITION_WORLD.y); }
void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD; float dist = length(to); vec3 m = normalize(n); if (dot(m, to) > 0.0) { m = -m; }
	vec2 g = abs(m.y) > 0.6 ? at.xz : U, w = max(fwidth(g), vec2(1e-4));
	vec4 q = texture(grain, g * 0.021), r = texture(grain, g * vec2(0.30, 0.05)); Made t = layer(1, g); vec2 d = abs(fract(g / 0.2 + 0.5) - 0.5) * 0.2, h = max(vec2(0.0042), w * 0.75), l = (1.0 - smoothstep(h - w * 0.5, h + w * 0.8, d)) * 0.0042 / h; l = mix(l, vec2(0.042), clamp(w * 12.0 - 0.6, 0.0, 1.0));
	vec3 c = to_light(vec3(0.60, 0.67, 0.66)) * mix(vec3(1.0), to_light(t.c * 0.5) / 0.2176, 0.8) * (0.55 + 0.6 * q.g) * (1.0 - 0.85 * max(l.x, l.y)) * (1.0 - 0.55 * smoothstep(0.45, 0.75, q.b * 0.5 + r.g * 0.5));
	c *= now * exp(-max(top - at.y, 0.0) * 0.28) + torchlit(at, m); c *= mix(vec3(1.0), vec3(0.50, 0.84, 0.82), smoothstep(0.0, 1.5, top - at.y));
	ALBEDO = to_out(min(airy_to(to_screen(c), to, dist), vec3(1.0)));
}
