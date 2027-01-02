shader_type spatial;
// What lives in the drowned baths (scripts/crawler.gd; tools/bake/crawler). One mesh, one draw. COLOR.a says what a bit of it is made of: 1: flesh, face and
// pieces of the building, which have their own place in the pictures; 0.8: something plain, in COLOR.rgb; 0.6: laid rope, the same; 0.4: something lit.
render_mode unshaded, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/stuff.gdshaderinc"
uniform sampler2D coat : filter_linear_mipmap_anisotropic, repeat_disable;          // colour; how much of a metal (1: none, 0.5: all)
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_disable;        // which way it slopes; how rough; how open
uniform sampler2D glow : filter_linear_mipmap, repeat_disable, hint_default_black;  // what shines by itself: its eyes, and whatever's alight inside it
uniform vec3 above = vec3(0.05);                       // the light where it is, from above and from below
uniform vec3 below = vec3(0.03);
uniform vec3 behind = vec3(0.04);                      // and what's behind it, round its edges
uniform vec4 heart = vec4(0.0);                        // the lamp in its chest; w: how bright
uniform vec3 ball_a; uniform vec3 ball_b; uniform vec3 iris = vec3(0.0, 0.0, 1.0);          // where its two eyes are, and where they're looking
uniform float eyes = 1.0;                              // how bright its eyes are
uniform float inside = 1.0;                            // and the rest of what's alight
uniform float water = -1000.0;                         // where the water is
uniform vec3 deep_ = vec3(0.006, 0.012, 0.013);
const vec3 LAMP = vec3(1.0, 0.50, 0.17);
varying vec3 at; varying vec3 n;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize(MODEL_NORMAL_MATRIX * NORMAL); POSITION = over_water(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), at.y, CAMERA_POSITION_WORLD.y); }

void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD; float dist = length(to); vec3 v = to / max(dist, 0.001), nn = normalize(n), nt = nn; vec3 paint = COLOR.rgb * COLOR.rgb, own = vec3(0.0); float metal = 0.0, rough = 0.72, open = 0.72;
	vec2 uv = vec2(UV.x, -UV.y); vec3 px = dFdx(at), py = dFdy(at); vec2 ux = dFdx(uv), uy = dFdy(uv); vec3 T = px * uy.y - py * ux.y, B = py * ux.x - px * uy.x; float s = max(dot(T, T), dot(B, B)); s = s > 0.0 ? 1.0 / sqrt(s) : 0.0; float flip = sign(ux.x * uy.y - uy.x * ux.y);
	if (COLOR.a > 0.9) {
		vec4 a = texture(coat, UV), r = texture(relief, UV); metal = clamp(2.0 - a.a * 2.0, 0.0, 1.0); rough = r.b; open = clamp((r.a - 0.25) / 0.75, 0.0, 1.0); paint = to_light(a.rgb) * 0.62; vec2 slope = (r.rg - 0.5) * 2.4;
		if (fine > 0.5 && dist < 5.0) { vec4 near = texture(grain, UV * 61.0), close = texture(grain, UV.yx * 173.0); float k = smoothstep(5.0, 1.0, dist); paint *= 1.0 + ((near.g - 0.5) * 0.34 + (close.r - 0.5) * 0.30) * k; slope += (near.rb - 0.5) * 0.34 * k; rough = clamp(rough + (near.b - 0.5) * 0.25 * k, 0.05, 1.0); }
		nt = normalize(nn + (T * slope.x + B * slope.y) * s * flip * 0.8); vec3 g = texture(glow, UV).rgb; float eye = UV.x > 0.874 && UV.y > 0.5 && UV.y < 0.751 ? 1.0 : 0.0; own = to_light(g) * 0.95 * inside;
		if (eye > 0.5) {                                 // yellow, like an animal's in a headlamp, and the black in the middle is a slit
			vec3 o = at - ball_a, e = at - ball_b; o = normalize(dot(o, o) < dot(e, e) ? o : e); float r = acos(clamp(dot(o, iris), -1.0, 1.0)), round_ = smoothstep(0.86, 0.74, r); vec3 side = normalize(cross(iris, vec3(0.0, 1.0, 0.001)) + 0.0001); float across = abs(dot(o, side)), up = abs(dot(o, cross(side, iris)));
			float black = smoothstep(0.030, 0.0, across - 0.115 * sqrt(max(1.0 - up * up * 2.9, 0.0))) * step(up, 0.587); float rays = 0.80 + 0.20 * sin(atan(dot(o, side), dot(o, cross(side, iris))) * 27.0);
			paint = mix(paint * vec3(0.9, 0.62, 0.30), vec3(0.5, 0.3, 0.02), round_) * (1.0 - black); own = vec3(1.0, 0.62, 0.035) * eyes * (round_ * (1.0 - black) * rays * mix(7.0, 3.0, smoothstep(0.35, 0.80, r)) + 0.05); rough = 0.12;
		}
	} else if (COLOR.a > 0.7) { rough = 0.6; }
	else if (COLOR.a > 0.5) {                            // three strands, laid round each other
		float q = (UV.x * 15.0 + UV.y * 17.0), w = fwidth(q); float g = abs(sin(q * PI)); g = mix(g, 0.64, smoothstep(0.35, 1.0, w)); paint *= 0.25 + 1.05 * g; rough = 0.95; nt = normalize(nn + normalize(B + 0.0001) * cos(q * PI) * 0.45 * smoothstep(1.0, 0.3, w));
	} else { own = paint * 2.2 * inside * (0.80 + 0.20 * sin(TIME * 7.0 + floor(at.x * 3.0) * 2.0) * sin(TIME * 4.3 + floor(at.z * 3.0))); paint = vec3(0.0); }
	vec3 fall = mix(below, above, nt.y * 0.5 + 0.5) * mix(0.35, 1.0, open) + ember_lit(at, nn) * mix(0.5, 1.0, open) + (torchlit(at, nt) - gazelit(at, nt) * smoothstep(0.55, 0.18, distance(at, gaze.xyz)) * 0.85) * mix(0.30, 1.0, open * open);          // (its own light, on its own nose: not so much of it)
	if (heart.w > 0.0) { vec3 o = heart.xyz - at; float d2 = dot(o, o); fall += LAMP * (heart.w * inside * (0.30 + 0.70 * max(dot(nt, o) / sqrt(d2 + 0.001), 0.0)) / (0.16 + d2 * 2.2)); }
	vec3 c = paint * fall * (1.0 - 0.75 * metal); float nv = clamp(dot(-v, nt), 0.02, 1.0), gloss = 1.0 - rough;
	c += behind * pow(1.0 - clamp(dot(-v, nn), 0.0, 1.0), 4.0) * (0.25 + 0.75 * max(nn.y, 0.0)) * mix(0.4, 1.0, open);
	if (torch.w > 0.0 && rough < 0.95) { float e = 2.0 / max(rough * rough * rough * rough, 0.004); c += mix(TORCH, TORCH * paint * 1.6, metal) * torch_glint(at, nt, min(e, 400.0), CAMERA_POSITION_WORLD) * (gloss * 0.9 + 0.05) * mix(0.30, 0.9, metal) * open; }          // (it's wet)
	if (at.y < water) { float d = water - at.y; c = mix(deep_ + vec3(0.0), c * vec3(0.55, 0.88, 0.85), exp(-d * 0.9)); own *= exp(-d * 0.7); }
	c = to_screen(c + own); ALBEDO = to_out(min(airy_to(c, to, dist * (own.r > 0.5 ? 0.45 : 1.0)), vec3(1.0)));
}
