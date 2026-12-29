// What a shiny thing shows of the room: a picture taken all round from the middle of it, bent to fit the walls.
uniform sampler2D around : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform sampler2D around2 : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform vec3 taken_at;                                 // where the picture was taken
uniform vec3 room_min; uniform vec3 room_max;          // the walls
uniform float rich = 1.0;                              // below 1: paler
uniform float lift = 1.0;                              // below 1: brighter shadows

vec3 all_round(vec3 d, float blur) {
	vec2 uv = vec2(atan(d.x, -d.z) / 6.28318 + 0.5, acos(clamp(d.y, -1.0, 1.0)) / 3.14159);
	vec3 a = textureLod(around, uv, blur).rgb;
	a = dusk > 0.001 ? mix(a, textureLod(around2, uv, blur).rgb, dusk) : a;
	return pow(max(mix(vec3(dot(a, vec3(0.3, 0.59, 0.11))), a, rich), vec3(0.0)), vec3(lift));
}

vec3 seen_from(vec3 p, vec3 r, float blur) {
	r += (1.0 - step(vec3(1e-4), abs(r))) * 1e-4; vec3 t = max((room_max - p) / r, (room_min - p) / r);
	return all_round(normalize(p + r * max(min(min(t.x, t.y), t.z), 0.0) - taken_at), blur);
}
