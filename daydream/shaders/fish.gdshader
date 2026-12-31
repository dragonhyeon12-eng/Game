shader_type spatial;
// Fish (tools/bake/fish.py), all of a shoal in one draw and nothing for the processor to do: where each of them is, which way it's going and how it bends
// to get there are worked out here. The instance's place is where it keeps to; INSTANCE_CUSTOM: how far along its round it is (turns), which coat, how
// fast its tail goes, how much it wanders. UV2: how much of a corner goes with a fin's own beat, and whether it's a fin.
render_mode unshaded, shadows_disabled, cull_disabled, skip_vertex_transform;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/deep.gdshaderinc"
uniform sampler2D coat : filter_linear_mipmap, repeat_disable;
uniform float coats = 1.0;
uniform vec3 reach = vec3(4.0, 0.6, 2.0);             // half as wide as its round is, each way
uniform float pace = 0.1;                             // turns a second; the sign: which way round
uniform float eight = 0.0;                            // 0: an oval, 1: a figure of eight
uniform float bend = 0.10;                            // how far its tail swings (of its length)
uniform float beat = 6.0;
uniform float wings = 0.0;                            // 1: a ray
uniform float shiny = 0.5;
uniform vec3 above = vec3(1.10, 1.16, 1.14);
uniform vec3 below = vec3(0.42, 0.56, 0.70);
varying vec2 uv; varying vec3 n; varying vec3 at; varying float dist; varying float thin;

vec3 way(float a, vec4 me) {
	vec3 p = vec3(sin(a) * reach.x, sin(a * 2.0 + me.w * 40.0) * reach.y, mix(cos(a), sin(a * 2.0) * 0.62, eight) * reach.z); float w = me.w;
	return p + vec3(sin(a * 5.0 + w * 91.0), sin(a * 4.0 + w * 57.0) * 0.7, cos(a * 7.0 + w * 23.0)) * w;
}

void vertex() {
	vec4 me = INSTANCE_CUSTOM; float s = length(MODEL_MATRIX[0].xyz); vec3 home = MODEL_MATRIX[3].xyz; float a = (TIME * pace + me.x) * 6.28318; vec3 p = VERTEX, m = NORMAL;
	vec3 o = way(a, me), f = way(a + sign(pace) * 0.02, me) - o; vec3 later = way(a + sign(pace) * 0.05, me) - way(a + sign(pace) * 0.03, me); f.y *= 0.75; f = normalize(f); later = normalize(later);
	vec3 side = normalize(cross(f, vec3(0.0, 1.0, 0.0))); float lean = clamp(dot(later - f, side) * (wings > 0.5 ? 6.0 : 1.6), -0.6, 0.6); vec3 up = normalize(cross(side, f) + side * lean); side = normalize(cross(f, up));
	float t = TIME * beat * me.z + me.x * 97.0 + me.w * 60.0;
	if (wings > 0.5) {                                   // a ray flies: the wave runs out along its wings and back
		float w = min(abs(p.z) * 2.0, 1.0), k = p.x < -0.17 ? 0.0 : 1.0; float lift = sin(t - w * 1.1 + p.x * 2.4); p.y += (lift * 0.17 * w * w + 0.02 * w) * k; m.z -= sign(p.z) * lift * 0.55 * w * k * m.y; p.y += (1.0 - k) * sin(t * 0.7 + p.x * 3.0) * 0.05 * (-0.17 - p.x);
	} else {                                             // and the rest swim: the wave runs down to their tails
		float q = clamp(0.5 - p.x, 0.0, 1.05), wave = t - q * 4.4; p.z += bend * (0.10 + q * q) * sin(wave) - bend * 0.10 * sin(t); m.x += bend * ((2.0 * q) * sin(wave) - (0.10 + q * q) * 4.4 * cos(wave)) * m.z;
		float flap = UV2.x; if (flap > 0.0) { float z = sign(VERTEX.z); p.z += z * flap * 0.045 * sin(t * 0.8 + 1.0 + z * 0.8); p.y += flap * 0.022 * cos(t * 0.8 + z * 0.8); }
	}
	at = home + o + (f * p.x + up * p.y + side * p.z) * s; n = normalize(f * m.x + up * m.y + side * m.z); uv = vec2(UV.x, UV.y + floor(me.y + 0.5) / coats); thin = UV2.y;
	dist = length(at - CAMERA_POSITION_WORLD); VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz; NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
}

void fragment() {
	vec4 c = texture(coat, uv); vec3 to = (at - CAMERA_POSITION_WORLD) / max(dist, 0.001), m = normalize(n); if (dot(m, to) > 0.0) { m = -m; }
	float up = mix(m.y * 0.5 + 0.5, 0.95, thin * 0.80); vec3 lit = mix(below, above, up * (0.55 + 0.45 * up));
	lit += vec3(0.80, 0.95, 0.92) * net(at) * max(m.y, 0.0) * 0.55;          // light come down through the waves
	vec3 col = c.rgb * lit; float edge = pow(1.0 - abs(dot(m, to)), 3.0); col = mix(col, vec3(0.62, 0.86, 0.94) * (0.45 + 0.65 * up), edge * 0.45 * (1.0 - thin * 0.6));
	vec3 r = reflect(to, m); float gleam = pow(max(dot(r, normalize(vec3(0.25, 0.90, 0.35))), 0.0), 9.0); col += vec3(0.92, 1.0, 0.98) * gleam * c.a * shiny * (1.0 - thin * 0.7);
	col += c.rgb * thin * 0.20;                          // (you can see some light through a fin)
	ALBEDO = to_out(clamp(through_water(min(col, vec3(1.0)), CAMERA_POSITION_WORLD, at), vec3(0.0), vec3(1.0)));
}
