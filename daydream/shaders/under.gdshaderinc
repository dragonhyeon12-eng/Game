// What water does to things under it, or outside a glass wall with the sea behind it (stop 9).
uniform vec4 pool[3];                                  // water: its surface, then x0, x1, and how strong the light under it is (0: none)
uniform vec4 deep = vec4(0.36, 0.66, 0.66, 0.0);       // what the water does to things under it
uniform sampler2D caustic : filter_linear_mipmap, repeat_enable, hint_default_black;      // real light through real waves (tools/bake/seabed.py)
uniform float gloomy = 0.0;                            // 1: hardly any light gets down there
uniform float sea_from = 1e6;                          // past this z there's sea outside the glass (stop 9): its light's on everything

// Under water: where the sun gets in at a window, the waves it comes down through cut it into strands. How much of them there is between you and here.
float strands(vec3 eye, vec3 v, float dist, float top) {
	vec3 s = the_sun(); float sum = 0.0, go = min(dist, 15.0) / 7.0;
	for (int i = 0; i < 7; i++) {
		vec3 p = eye + v * go * (float(i) + 0.5); if (p.y > top) { break; }
		vec2 q = p.xz + s.xz / s.y * (top - p.y); sum += (0.10 + smoothstep(0.40, 0.80, textureLod(caustic, q * 0.21 + vec2(TIME * 0.012, TIME * 0.008), 1.0).g) * 1.5) * through(p);
	}
	return sum * go;
}

vec3 watery(vec3 c, vec3 at, vec3 nn, vec3 v, float dist, vec3 eye) {
	float sea = smoothstep(sea_from, sea_from + 4.5, at.z) * (at.z > 11.1 || at.x > 84.3 ? 1.0 : 0.0);
	if (sea > 0.0) {                                    // blue, with the net of light going over it; and what's in the channel's water is under that too
		vec2 q = at.xz + vec2(0.267, 0.40) * (15.0 - at.y) + nn.xz * 0.6; vec2 u = q * 0.26 + vec2(TIME * 0.015, TIME * 0.011), w = vec2(q.x * 0.8 - q.y * 0.6, q.x * 0.6 + q.y * 0.8) * 0.21 - vec2(TIME * 0.012, -TIME * 0.013); float net = min(texture(caustic, u).r, texture(caustic, w).r) * 1.7 + texture(caustic, u).r * 0.25;
		float wet_ = smoothstep(-2.68, -2.74, at.y) * step(-4.6, at.y); vec3 blue = mix(vec3(0.70, 0.86, 0.92), vec3(0.46, 0.76, 0.80), wet_ * 0.75) * (0.90 + 0.14 * nn.y); c = mix(c, c * blue + (c * blue * 0.55 + vec3(0.06, 0.09, 0.09)) * (net - 0.12) * (0.55 + 0.45 * max(nn.y, 0.0) + 0.35 * wet_), sea);
	}
	for (int i = 0; i < 3; i++) {                       // under water
		if (pool[i].w > 0.0 && at.z < sea_from + 1.0 && at.y < pool[i].x && at.x > pool[i].y && at.x < pool[i].z) {
			float under = pool[i].x - at.y; vec3 s = the_sun(); vec2 q = at.xz + s.xz / s.y * under; vec2 u = q * 0.31 + vec2(TIME * 0.017, TIME * 0.012) + vec2(sin(TIME * 0.31), cos(TIME * 0.27)) * 0.03, w = vec2(q.x * 0.8 - q.y * 0.6, q.x * 0.6 + q.y * 0.8) * 0.255 - vec2(TIME * 0.014, -TIME * 0.015) + 0.31;
			float net = min(texture(caustic, u).r, texture(caustic, w).r) * 1.8 + texture(caustic, u).r * 0.25; float soft = smoothstep(0.0, 0.30, under) * exp(-under * 0.10);          // (just under the surface it hasn't come together yet)
			c *= mix(vec3(1.0), deep.rgb, clamp(0.30 + under * 0.24, 0.0, 0.85)); c += (c * 0.95 + vec3(0.05, 0.07, 0.065) * (1.0 - gloomy)) * (net - 0.16) * soft * min(pool[i].w, 1.0) * (0.45 + 0.55 * max(nn.y, 0.0));
		}
		if (gloomy < 0.5 && pool[i].w > 0.0 && fine > 0.5 && eye.y < pool[i].x && eye.x > pool[i].y && eye.x < pool[i].z) {
			c += (vec3(0.86, 1.0, 0.96) - c * 0.6) * (1.0 - exp(-strands(eye, v, dist, pool[i].x) * 0.13));
		}
	}
	return c;
}
