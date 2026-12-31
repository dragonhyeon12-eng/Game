// The ceiling that doesn't end (stop 13): a grid of lamps let into it, as far as there is. The ceiling draws them, and so does the water under it.
uniform float every = 4.6;                             // metres from one to the next
uniform float half_ = 0.72;                            // and half as wide as this each
uniform float alive = 1.0;                             // how many of them still work
uniform vec4 way = vec4(0.0);                          // the last ones to stay on: along here, from and to
uniform float way_on = 0.0;
uniform vec3 lamp_c = vec3(0.88, 0.96, 1.0);

float one_of(vec2 id) {
	float h = hash1(id + 17.0), a = smoothstep(h - 0.02, h, alive * 1.02 - 0.01);
	if (way_on > 0.0) { vec2 p = (id + 0.5) * every - way.xy, d = way.zw - way.xy; float t = clamp(dot(p, d) / dot(d, d), 0.0, 1.0); a = max(a, step(length(p - d * t), every * 0.62) * way_on * (0.55 + 0.45 * step(0.35, hash1(id + 5.0)))); }
	float bad = step(alive > 0.95 ? 0.985 : 0.86, hash1(id + 3.1)); return a * (1.0 - bad * 0.92 * step(0.42, hash1(vec2(floor(TIME * (7.0 + h * 9.0)), h * 91.0)) * (0.6 + 0.4 * sin(TIME * 0.7 + h * 40.0))));          // (some of them are going)
}

// How much lamp there is at p, looking at a patch w wide.
float panels(vec2 p, vec2 w) {
	vec2 c = p / every, id = floor(c), f = (fract(c) - 0.5) * every; w = max(w, vec2(0.004)); vec2 a = clamp((half_ - abs(f)) / w + 0.5, 0.0, 1.0) * min(vec2(1.0), 2.0 * half_ / w);
	float far = clamp(max(w.x, w.y) / every * 1.6 - 0.5, 0.0, 1.0), all = 4.0 * half_ * half_ / (every * every) * max(alive, way_on * 0.02); return mix(a.x * a.y * one_of(id), all, far);
}
