// What's over the water, as a second eye sees it from just as far under (scripts/upside.gd): the real thing, where the picture from the middle of the
// room only has the walls right.
uniform sampler2D from_below : filter_linear, repeat_disable, hint_default_black;
uniform float planar = 0.0;                            // is there one?

// `seen`: what there is otherwise. `n`: which way the surface leans, `screen`: where on the screen this is, `soft`: how blurred (a polished floor isn't quite a mirror).
vec3 from_under(vec3 seen, vec3 n, vec2 screen, mat4 view, float soft) {
	if (planar < 0.5) { return seen; }
	vec3 l = (view * vec4(n.x, 0.0, n.z, 0.0)).xyz; vec2 u = vec2(screen.x, 1.0 - screen.y) + vec2(l.x, -l.z * 0.9) * 0.42; vec2 e = smoothstep(vec2(0.0), vec2(0.03), u) * smoothstep(vec2(0.0), vec2(0.03), 1.0 - u); float w = e.x * e.y; if (w <= 0.0) { return seen; }
	vec3 c = textureLod(from_below, u, 0.0).rgb;
	if (soft > 0.0) { c = c * 0.28 + 0.18 * (textureLod(from_below, u + vec2(soft, soft * 0.4), 0.0).rgb + textureLod(from_below, u + vec2(-soft * 0.4, soft), 0.0).rgb + textureLod(from_below, u - vec2(soft, soft * 0.4), 0.0).rgb + textureLod(from_below, u - vec2(-soft * 0.4, soft), 0.0).rgb); }
	return mix(seen, c, w);
}
