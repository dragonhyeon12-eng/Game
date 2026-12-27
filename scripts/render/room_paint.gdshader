shader_type canvas_item;
// Paints the plan room_map.gdshaderinc reads, in two passes (across, then down), from flat pictures of the walls, the
// floor and ceiling heights, the furniture and the lamps (room_map.gd). Distances to a wall are exact within reach.
render_mode unshaded, blend_disabled;

uniform bool down = false;
uniform sampler2D walls : filter_nearest, repeat_disable;       // first pass: what stands where
uniform sampler2D floors : filter_nearest, repeat_disable;
uniform sampler2D ceilings : filter_nearest, repeat_disable;
uniform sampler2D stuff : filter_nearest, repeat_disable;
uniform sampler2D lamps : filter_nearest, repeat_disable;
uniform sampler2D across : filter_nearest, repeat_disable;      // second pass: the first's result
const int REACH = 12;       // pixels: ROOM_REACH at ROOM_PX over room_size (64 m)

void fragment() {
	vec2 cell = floor(UV * 2.0);
	vec2 q = UV * 2.0 - cell;
	vec2 px = vec2(1.0 / 512.0);
	vec4 res = vec4(0.0);
	if (cell.x < 0.5 && cell.y < 0.5) {
		float best = 1.0;
		float shade = 0.0;
		float sum = 0.0;
		for (int i = -REACH; i <= REACH; i++) {
			float x = float(i);
			float w = exp(-x * x / 14.0);
			sum += w;
			if (!down) {
				vec2 s = clamp(q + vec2(x, 0.0) * px, vec2(0.0), vec2(0.999));
				if (texture(walls, s).r > 0.5) {
					best = min(best, abs(x) / float(REACH));
				}
				shade += texture(stuff, s).r * w;
			} else {
				vec4 t = texture(across, clamp(q + vec2(0.0, x) * px, vec2(0.0), vec2(0.999)) * 0.5);
				best = min(best, length(vec2(t.r * float(REACH), x)) / float(REACH));
				shade += t.a * w;
			}
		}
		res = vec4(best, down ? texture(across, q * 0.5).gb : vec2(texture(floors, q).r, texture(ceilings, q).r), shade / sum);
	} else if (cell.x > 0.5) {
		bool soft = cell.y > 0.5;
		if (!soft) {
			res = vec4(down ? texture(across, UV).rgb : texture(lamps, q).rgb, 1.0);
		} else {
			vec3 sum = vec3(0.0);
			float all = 0.0;
			for (int i = -14; i <= 14; i++) {
				float x = float(i);
				float w = exp(-x * x / 60.0);
				vec2 s = clamp(q + (down ? vec2(0.0, x) : vec2(x, 0.0)) * px, vec2(0.0), vec2(0.999));
				sum += (down ? texture(across, s * 0.5 + 0.5).rgb : texture(lamps, s).rgb) * w;
				all += w;
			}
			res = vec4(sum / all, 1.0);
		}
	}
	COLOR = res;
}
