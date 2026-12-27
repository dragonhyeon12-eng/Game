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
			vec3 c = what[i].rgb * a;
			sum += dirs ? l * max(c.r, max(c.g, c.b)) : c;
		}
	}
	COLOR = vec4(sum, 1.0);
}
