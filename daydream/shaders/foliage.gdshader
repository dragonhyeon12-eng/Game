shader_type spatial;
// Leaves: sprays of them from one sheet (tools/bake/leaves.py), on trees, bushes, hedges and walls (tools/bake/grow.py).
// COLOR: how open a spray is, which green it is, how much it sways. UV2: where its light is, if that's been worked out.
render_mode unshaded, shadows_disabled, cull_disabled, world_vertex_coords;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/stuff.gdshaderinc"
#include "res://shaders/air.gdshaderinc"
uniform sampler2D leaves : filter_linear_mipmap, repeat_disable;
uniform sampler2D light : filter_linear, repeat_disable;
uniform float many = 0.0;
uniform float lit = 0.0;
uniform float bright = 1.0;
uniform vec3 shaft = vec3(0.0);                        // the sun, where it gets through a gap in the cloud (the same gaps as the beams)
uniform vec3 to_key = vec3(0.45, 0.80, 0.40);
uniform vec3 key = vec3(0.42, 0.40, 0.34);
uniform vec3 above = vec3(0.66, 0.69, 0.74);
uniform vec3 green = vec3(0.30, 0.43, 0.15);
uniform vec3 green2 = vec3(0.47, 0.56, 0.21);
uniform vec3 late = vec3(1.0);                         // what the evening does to it
uniform float pale = 0.0;                              // how far its petals go toward white
uniform float outside = 0.0;
uniform float wind = 1.0;
uniform vec4 you = vec4(0.0, -100.0, 0.0, 0.0);        // where you are, and how far round you it's pushed aside
varying vec3 at; varying vec3 n; varying vec4 tint; varying float open;

void vertex() {
	at = VERTEX; n = normalize(NORMAL); tint = COLOR; vec3 root = MODEL_MATRIX[3].xyz; float t = TIME;
	float g = sin(t * 1.05 + root.x * 0.7 + root.z * 0.5) + 0.5 * sin(t * 2.2 + at.x * 0.8 - at.z * 0.6), f = sin(t * 4.3 + at.x * 5.0 + at.z * 4.0 + COLOR.g * 30.0);
	at += (vec3(0.075, -0.012, 0.045) * g + vec3(0.011, 0.014, -0.010) * f) * COLOR.b * wind;
	if (you.w > 0.0) { vec3 o = at - you.xyz; float d = length(o.xz), push = smoothstep(you.w, 0.05, d) * smoothstep(2.0, 1.2, o.y) * min(COLOR.b * 3.0 + 0.3, 1.0); at.xz += o.xz / max(d, 0.05) * push * 0.22; at.y -= push * 0.10; }
	VERTEX = at; open = COLOR.r; POSITION = over_water(PROJECTION_MATRIX, VIEW_MATRIX * vec4(VERTEX, 1.0), VERTEX.y, CAMERA_POSITION_WORLD.y);
}

void fragment() {
	vec4 t = texture(leaves, UV); vec2 px = fwidth(UV) * vec2(textureSize(leaves, 0)); float mip = max(log2(max(max(px.x, px.y), 1.0)), 0.0);
	vec3 to = at - CAMERA_POSITION_WORLD; float dist = length(to); vec3 v = to / max(dist, 0.001); vec3 nn = normalize(n); float flat_on = abs(dot(v, normalize(cross(dFdx(at), dFdy(at)))));          // (a spray seen along its edge would be a streak)
	if (t.a * (1.0 + mip * 0.12) * smoothstep(0.03, 0.26, flat_on) < 0.46) { discard; }
	vec3 leaf = to_light(mix(green, green2, tint.g)); float hue = max(t.r, max(t.g, t.b)) - min(t.r, min(t.g, t.b)); float petal = smoothstep(0.10, 0.16, t.r - t.g) * smoothstep(0.55, 0.65, t.r);
	vec3 shade = pow(to_light(t.rgb) / 0.2176, vec3(1.25)); vec3 base = mix(leaf * shade, mix(to_light(t.rgb), vec3(1.0, 0.95, 0.94), pale * smoothstep(0.35, 0.8, t.g)), petal);
	vec3 s = normalize(to_key); float lit_up = pow(max(dot(v, s), 0.0), 4.0); vec3 fall;
	if (lit > 0.5 && UV2.x > 0.0) { fall = texture(light, UV2).rgb; fall = by_street(fall * fall * 4.0, at, nn, many); float l = dot(fall, vec3(0.33)); fall *= 0.80 + 0.40 * open; fall += fall * vec3(1.0, 1.05, 0.55) * lit_up * 0.9 * smoothstep(0.3, 1.2, l); }
	else {
		float d = clamp(dot(nn, s) * 0.62 + 0.38, 0.0, 1.0); float o2 = open * open; fall = to_light(above) * (0.30 + 0.70 * open) * (0.62 + 0.38 * nn.y) * open + to_light(key) * 5.0 * d * o2 * (0.55 + 0.45 * open); fall += to_light(key) * vec3(4.4, 4.8, 2.2) * lit_up * o2;
	}
	fall += torchlit(at, nn) * (0.35 + 0.65 * open);
	if (shaft.r > 0.0) { fall += shaft * through(at) * (0.25 + 0.75 * open) * 0.7; }
	fall *= bright; if (outside > 0.5) { vec3 c = clouded(at.xz); fall *= c * c; }
	float sun_ = dot(fall, vec3(0.33)); fall /= 1.0 + max(sun_ - 1.2, 0.0) * 0.34;          // (a leaf in the sun stays a leaf, not a light)
	vec3 c = base * fall; { float g = dot(c, vec3(0.30, 0.59, 0.11)); c *= 1.0 / (1.0 + max(g - 0.20, 0.0) * mix(2.4, 0.6, petal)); c = mix(c, vec3(g / (1.0 + max(g - 0.20, 0.0) * 2.4)) * vec3(1.04, 1.0, 0.80), smoothstep(0.25, 1.2, g) * 0.20 * (1.0 - petal)); } c += vec3(0.05) * fall * pow(1.0 - abs(dot(v, nn)), 3.0) * (1.0 - petal);
	ALBEDO = to_out(min(with_beams(airy_to(to_screen(c) * mix(vec3(1.0), late, dusk), to, dist), CAMERA_POSITION_WORLD, at), vec3(1.0)));
}
