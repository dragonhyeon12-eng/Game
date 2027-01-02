shader_type canvas_item;
// The air itself, first half (scripts/vapour.gd). What you can see is cut into sixteen sheets going away from you, each half as far again as the last,
// and laid out as sixteen small pictures, four by four. Here: how thick the mist is in each bit of each sheet, and how much light there is in it.
render_mode unshaded, blend_disabled;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 eye;
uniform mat4 look;                                      // across, up, ahead: as long as the picture is wide, high, 1
uniform vec4 body = vec4(0.02, 0.6, 1.4, 0.7);          // how thick, up to what height, how soon it thins over that, how uneven
uniform float floor_ = 0.0;                             // as thick as that at least, however high up
uniform vec3 own = vec3(0.02);                          // what it looks like where no lamp is near (light, not screen colours)
uniform sampler2D by_floor : filter_linear, repeat_disable, hint_default_white;          // how light it is over every bit of floor, next to most of the place (tools/bake/airlight.py)
uniform vec4 floor_at = vec4(0.0);                      // from where (x, z), one over how far across and down; 0: nobody's worked it out
uniform vec3 storeys = vec3(0.0, 900.0, 900.0);         // how high each floor is
uniform float floors = 1.0;
uniform vec3 dry_at = vec3(0.0, -900.0, 0.0);          // where none gets in: the inside of a train, and half how big that is
uniform vec3 dry_half = vec3(0.0);
uniform float sunk = 0.0;                               // 1: you're in the water, and in there it isn't mist, it's just dark
uniform vec3 drift = vec3(0.10, 0.0, 0.05);             // metres a second
uniform vec4 lamp_at[12];                               // what shines in it: where, how far it reaches
uniform vec4 lamp_c[12];                                // what colour, how bright; w: 1 if it only shines downward
uniform int lamps = 0;
uniform vec4 sheets = vec4(0.5, 3.0, 0.0, 0.0);         // where the first sheet ends, sheets to a doubling

void fragment() {
	vec2 u = UV * 4.0, tile = floor(u), p = fract(u) * 2.0 - 1.0; float k = tile.x + tile.y * 4.0; vec3 way = look[2].xyz + look[0].xyz * p.x + look[1].xyz * p.y; way = normalize(way);
	float b = sheets.x * exp2(k / sheets.y), a = k < 0.5 ? 0.0 : sheets.x * exp2((k - 1.0) / sheets.y), d = mix(a, b, 0.5); vec3 at = eye + way * d; vec3 q = at - drift * TIME;
	// banks of it, and wisps on them, going over each other
	float big = textureLod(grain, (q.xz + q.y * vec2(0.31, 0.17)) * 0.043, 0.0).b, small = textureLod(grain, (q.zx + vec2(q.y * 0.9, -q.y * 0.6) + TIME * 0.05) * 0.16, 1.0).g; float n = smoothstep(0.26, 0.78, big * 0.62 + small * 0.42);
	float high = exp(-max(at.y - body.y - (big - 0.5) * body.z * 1.3 * body.w, 0.0) / body.z); float thick = (body.x * high + floor_) * mix(1.0, n * 2.1, body.w);
	vec3 in_ = abs(at - dry_at) - dry_half; thick *= smoothstep(-0.10, 0.10, max(in_.x, max(in_.y, in_.z)));
	vec3 l = own;
	if (floor_at.z > 0.0) { vec2 g = clamp((at.xz - floor_at.xy) * floor_at.zw, vec2(0.0), vec2(1.0)); float s = (at.y > storeys.y - 0.7 ? 1.0 : 0.0) + (at.y > storeys.z - 0.7 ? 1.0 : 0.0); g.y = (clamp(g.y, 0.02, 0.98) + min(s, floors - 1.0)) / floors; vec3 r = textureLod(by_floor, g, 0.0).rgb; l *= mix(vec3(1.0), min(r * r * 4.0, vec3(1.7)), 0.85); }
	l += vec3(0.62, 0.74, 1.0) * bolt.w * 0.30;
	for (int i = 0; i < lamps; i++) { vec3 o = lamp_at[i].xyz - at; float r2 = dot(o, o), w = clamp(1.0 - r2 / (lamp_at[i].w * lamp_at[i].w), 0.0, 1.0); l += lamp_c[i].rgb * (w * w / (0.10 + r2) * mix(1.0, clamp(o.y / sqrt(r2 + 0.01) * 1.25 + 0.12, 0.0, 1.0), lamp_c[i].w)); }
	if (streets > 0.5) { for (int i = 0; i < 8; i++) { vec4 s = i < 4 ? street_a[i] : street_b[i - 4]; vec3 o = s.xyz - at; float r2 = dot(o, o); l += SODIUM * (s.w * 1.9 * clamp(o.y / sqrt(r2 + 0.01) * 1.4 + 0.10, 0.0, 1.0) / (0.35 + r2)); } }
	if (passing.x > -800.0) { l += vec3(1.0, 0.80, 0.50) * by_train(at) * 0.10; }
	if (torch.w > 0.0) { vec3 o = at - torch.xyz; float r = max(length(o), 0.05), c = dot(o / r, torch_way.xyz); l += TORCH * (torch.w * (0.30 * pow(max(c, 0.0), 60.0) + 0.14 * smoothstep(0.80, 0.97, c)) * mix(0.55, 1.45, n) / (0.45 + r * 0.42 + r * r * 0.085)); }
	if (gaze.w > 0.0) {          // (at a few places in each bit: it's narrow, and the bits aren't)
		vec3 e = (look[0].xyz / 128.0) * d, f = (look[1].xyz / 80.0) * d, g = way * (b - a) * 0.25; float s = gaze_at(at + e * 0.5 + f * 0.2 - g, 1.3) + gaze_at(at - e * 0.5 - f * 0.2 + g, 1.3) + gaze_at(at + e * 0.2 - f * 0.5 + g, 1.3) + gaze_at(at - e * 0.2 + f * 0.5 - g, 1.3);
		float r = length(at - gaze.xyz); l += GAZE * (gaze.w * s * 0.25 * 0.16 * mix(0.55, 1.45, n) / (0.50 + r * 0.16 + r * r * 0.012)); }
	l *= mix(vec3(1.0), vec3(0.10, 0.19, 0.20), sunk); thick *= 1.0 - 0.68 * sunk;
	COLOR = vec4(sqrt(l / (1.0 + 0.86 * l)), 1.0 - exp(-thick * (b - a)));
}
