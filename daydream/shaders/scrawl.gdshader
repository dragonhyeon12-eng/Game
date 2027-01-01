shader_type spatial;
// Black paint on a wall, by hand: writing, or an eye. (tools/bake/scrawl.py.) red: the paint; green: what's in the middle of an eye, which can
// look about; blue: the same eye shut.
render_mode unshaded, shadows_disabled, cull_back, blend_mix, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D ink : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D ink2 : filter_linear_mipmap_anisotropic, repeat_disable;          // what it says later
uniform float turned = 0.0;
uniform float eye = 0.0;                               // 1: it's an eye
uniform float open = 1.0;
uniform float sees = 1.0;                              // it follows you
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);          // which bit of the picture
uniform vec3 colour = vec3(0.030, 0.028, 0.030);
uniform float round_ = 0.0;                            // how round the wall is it's on: its radius (less than nothing: you're inside it)
varying vec3 at; varying vec3 n; varying vec2 look;
void vertex() {
	if (round_ != 0.0) { float a = VERTEX.x / round_; VERTEX = vec3(sin(a) * round_, VERTEX.y, (cos(a) - 1.0) * round_); NORMAL = vec3(sin(a), 0.0, cos(a)); }
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize(MODEL_NORMAL_MATRIX * NORMAL); vec3 to = normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz); vec3 x = normalize(MODEL_MATRIX[0].xyz), y = normalize(MODEL_MATRIX[1].xyz); look = vec2(dot(to, x), -dot(to, y)); POSITION = over_water(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), at.y, CAMERA_POSITION_WORLD.y);
}
void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD; float dist = length(to); vec2 uv = part.xy + UV * part.zw; float a;
	if (eye > 0.5) { vec3 q = texture(ink, uv).rgb; vec2 go = look * vec2(0.085, 0.045) * sees * part.zw; float p = texture(ink, uv - go).g; a = mix(q.b, max(q.r, p * smoothstep(0.02, 0.10, texture(ink, uv).g + 0.10)), open); }
	else { a = mix(texture(ink, uv).r, texture(ink2, uv).r, turned); }
	if (a < 0.01) { discard; }
	vec3 c = colour + TORCH * torch_glint(at, normalize(n), 60.0, CAMERA_POSITION_WORLD) * 0.05; ALBEDO = to_out(min(airy_to(c, to, dist), vec3(1.0))); ALPHA = a * 0.95;
}
