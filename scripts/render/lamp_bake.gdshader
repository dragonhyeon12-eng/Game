shader_type canvas_item;
// Paints what every lamp adds at every point of a grid through the area: a stack of floor plans side by side, the
// light's colour in the top half and the way it comes from in the bottom half. fast.gdshaderinc reads it.
render_mode unshaded, blend_disabled;

uniform int count = 0;
uniform vec4 where[160];      // xyz position, w range
uniform vec4 what[160];       // rgb colour x energy (linear), a attenuation
uniform vec4 cone[160];       // xyz direction, w cos(angle); w <= -2: all round
uniform float edge[160];      // a cone's own attenuation
uniform vec3 lamp_min;
uniform vec3 lamp_cell;
uniform vec3 lamp_dim;
uniform float lamp_cols;
uniform vec2 lamp_px;
uniform float lamp_half;
uniform sampler2D room_map : filter_linear, repeat_disable;     // walls stop light (room_map.gd: red = how far the nearest is)
uniform vec3 room_min;
uniform float room_size = 0.0;                                  // 0: not known, nothing's in the way
const float LEAK = 0.3;                                         // what gets there anyway, off the other walls

// How much of a lamp's light gets from it to a point, walls being in the way. Steps along the plan, as far each time as there's
// room; the walls of the storey you're on only, and only for lamps and points on it.
float clear_way(vec3 p, vec3 to) {
	float f = room_min.y;
	if (room_size <= 0.0 || p.y < f - 0.6 || p.y > f + 5.0 || p.y + to.y > f + 4.6 || p.y + to.y < f - 0.6) {
		return 1.0;
	}
	float len = length(to.xz);
	if (len < 0.7) {
		return 1.0;
	}
	vec2 way = to.xz / len;
	float t = 0.4;                    // (a point inside a wall belongs to the side the lamp's on)
	float open = 1.0;
	for (int i = 0; i < 10; i++) {
		vec2 q = (p.xz + way * t - room_min.xz) / room_size;
		vec2 e = min(q, 1.0 - q);
		if (min(e.x, e.y) < 0.0 || t > len - 0.35) {
			break;
		}
		float d = texture(room_map, clamp(q, vec2(0.002), vec2(0.998)) * 0.5).r * 1.5;
		open = min(open, smoothstep(0.02, 0.16, d));
		if (open <= 0.0) {
			break;
		}
		t += max(d * 0.95, 0.16);
	}
	return mix(LEAK, 1.0, open);
}

void fragment() {
	vec2 px = UV * lamp_px;
	bool dirs = px.y >= lamp_half;
	if (dirs) {
		px.y -= lamp_half;
	}
	vec2 tile = floor(px / lamp_dim.xz);
	float layer = tile.y * lamp_cols + tile.x;
	vec2 xz = px - tile * lamp_dim.xz;
	vec3 p = lamp_min + vec3(xz.x, layer + 0.5, xz.y) * lamp_cell;
	vec3 sum = vec3(0.0);
	if (layer < lamp_dim.y) {
		for (int i = 0; i < count; i++) {
			vec3 to = where[i].xyz - p;
			float d = length(to);
			float nd = d / where[i].w;
			if (nd >= 1.0) {
				continue;
			}
			nd *= nd;
			nd = 1.0 - nd * nd;
			// (nearer than half a square, a lamp's peak falls between the points: held level)
			float a = nd * nd * pow(max(d, 0.5 * lamp_cell.x), -what[i].a);
			vec3 l = to / max(d, 1e-4);
			if (cone[i].w > -1.5) {
				float s = max(dot(-l, cone[i].xyz), cone[i].w);
				a *= 1.0 - pow(max(1e-4, (1.0 - s) / (1.0 - cone[i].w)), edge[i]);
			}
			vec3 c = what[i].rgb * a * clear_way(p, to);
			sum += dirs ? l * max(c.r, max(c.g, c.b)) : c;
		}
	}
	COLOR = vec4(sum, 1.0);
}
