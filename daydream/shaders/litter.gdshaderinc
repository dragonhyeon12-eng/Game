// What lies about on a floor: pebbles and chips, dead leaves and paper, twigs (scripts/litter.gd). None of it's kept anywhere. There's a square of it
// that goes where you go, every piece put down by the graphics chip: as one drops out of reach behind you it's picked up and put down ahead, a
// different one, in a place of its own. Where the floor is, how high, how much would gather there and where its light is come from one picture, seen
// from above (tools/bake/floors.py).
#include "res://shaders/common.gdshaderinc"
uniform sampler2D floors : filter_nearest, repeat_disable;
uniform vec3 floors_at = vec3(0.0, 0.0, 1.0);          // from where (x, z), one over how big a square of it is
uniform vec3 floors_n = vec3(1.0);                     // how many across, how many down, which storey
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float box = 15.0;                              // how wide the square is that goes with you
uniform int what = 0;                                  // 0: pebbles and chips, 1: leaves and paper, 2: twigs
uniform vec3 much = vec3(0.5);                         // how many: on a hard floor, in a street, on the ground
uniform float big = 1.0;
uniform vec2 wind = vec2(0.0);                         // what blows along, and how far at a time
uniform float papers = 0.3;                            // of what's flat, how much of it is paper
varying flat vec4 me; varying flat vec4 me2; varying vec3 at;

vec4 dice(vec3 p) { vec4 q = fract(vec4(p.xyzx) * vec4(0.1031, 0.1030, 0.0973, 0.1099)); q += dot(q, q.wzxy + 33.33); return fract((q.xxyz + q.yzzw) * q.zywx); }
float two(vec2 b) { return (b.x * 255.0 * 256.0 + b.y * 255.0) / 65535.0; }

// Where this one is, how big, which way round. -> false: there isn't one. `light_at`: where its light is (x < 0: nobody's worked it out).
bool put_down(vec4 who, vec3 eye, mat4 proj, vec2 port, out vec3 p, out float s, out float turn, out vec2 light_at, out float sort_, out vec4 me_, out vec4 me2_) {
	vec2 id = who.xy * box, blown = vec2(0.0); float spin = 0.0, hop = 0.0; p = vec3(0.0); s = 0.0; turn = 0.0; light_at = vec2(-1.0); sort_ = 0.0; me_ = vec4(0.0); me2_ = vec4(0.0);
	if (what == 1 && dot(wind, wind) > 0.0) {           // a gust, now and then, each piece in its own time
		float every = 9.0 + who.z * 31.0, c = TIME / every + who.w * 7.0, k = floor(c), f = fract(c) * every / 1.6, e = smoothstep(0.0, 1.0, f); blown = wind * (k + e) * (0.4 + who.w); spin = (k + e) * 2.3; hop = f < 1.0 ? sin(f * 3.14159) * 0.05 : 0.0;
	}
	vec2 cell = floor((eye.xz - id - blown) / box + 0.5); me_ = dice(vec3(cell + 0.5, who.z * 91.7 + float(what) * 13.0)); me2_ = dice(vec3(cell.yx - 3.5, who.w * 57.3 + 5.0)); vec2 q = cell * box + id + blown + (me_.xy - 0.5) * 2.0;
	vec2 g = (q - floors_at.xy) * floors_at.z; if (g.x < 0.0 || g.y < 0.0 || g.x >= floors_n.x || g.y >= floors_n.y) { return false; }
	ivec2 k = ivec2(g) + ivec2(0, int(floors_n.y * floors_n.z + 0.5)); int w = int(floors_n.x + 0.5); vec4 a = texelFetch(floors, k, 0); if (a.b < 0.02) { return false; }
	vec4 b = texelFetch(floors, k + ivec2(w, 0), 0), c = texelFetch(floors, k + ivec2(2 * w, 0), 0); sort_ = floor(b.b * 255.0 / 40.0 + 0.5); float here = sort_ > 2.5 ? much.z : (sort_ > 1.5 ? much.y : much.x);
	float heap = smoothstep(0.34, 0.62, textureLod(grain, q * 0.045, 1.0).g * 0.7 + textureLod(grain, q * 0.19 + 0.3, 1.0).r * 0.3); if (me_.z > here * (0.18 + a.b) * (0.25 + 1.6 * heap)) { return false; }          // (it lies in drifts)
	p = vec3(q.x, two(a.rg) * 128.0 - 64.0 + hop, q.y); float d = length(p - eye), flat_d = length(q - eye.xz);
	s = (what == 0 ? mix(0.0040, 0.021, me_.w * me_.w * me_.w) : what == 1 ? mix(0.024, 0.052, me_.w) : mix(0.05, 0.16, me_.w * me_.w)) * big * smoothstep(box * 0.5 - 1.0, box * 0.5 - 3.4, flat_d);
	if (s * abs(proj[1][1]) * port.y / max(d, 0.05) < (what == 2 ? 6.0 : 1.3)) { return false; }                                        // (smaller than a dot on the screen: not there, rather than crawling)
	turn = me2_.x * 6.28318 + spin; light_at = c.b > 0.5 ? vec2(two(b.rg), two(c.rg)) : vec2(-1.0); return s > 0.0;
}
