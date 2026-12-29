// What every surface here shares. The pictures already hold their light (Blender, tools/bake), in screen colours, so nothing is lit here.
// `haze` is the far colour of the air.
global uniform vec4 haze;         // rgb, 1 / distance
global uniform float dusk;        // 0 day .. 1 evening
global uniform float fine;        // the picture quality: 0 LOW .. 3 ULTRA
global uniform float cloudy;      // how dark a cloud's shadow is out here (0: indoors)
global uniform vec4 sunny;        // toward the sun; w: how much the air shines round it

vec3 to_out(vec3 c) {             // screen colour -> what this renderer wants from ALBEDO
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
#endif
}

vec3 airy(vec3 c, float dist) {
	return mix(c, haze.rgb, 1.0 - exp(-dist * haze.a));
}

// The same, knowing which way you're looking: haze is brighter toward the sun, because it's lit from behind.
vec3 airy_to(vec3 c, vec3 to, float dist) {
	float a = max(dot(to, sunny.xyz) / max(dist, 0.001), 0.0); a *= a; float k = 1.0 - exp(-dist * haze.a * (1.0 + a * a * 1.6 * sunny.w));
	return mix(c, mix(haze.rgb, vec3(1.0, 0.96, 0.88), a * a * sunny.w), k);
}

// The shadows of clouds, going over slowly. What a lit colour is multiplied by.
vec3 clouded(vec2 p) {
	if (cloudy <= 0.0) { return vec3(1.0); }
	p += vec2(TIME * 1.5, TIME * 0.7);
	float s = sin(p.x * 0.041 + 1.7 * sin(p.y * 0.023)) * sin(p.y * 0.037 + 1.3 * sin(p.x * 0.029 + 2.0)) + 0.16 * sin(p.x * 0.17 + p.y * 0.09) * sin(p.y * 0.21 - p.x * 0.05);
	return mix(vec3(1.0), vec3(0.68, 0.75, 0.86), smoothstep(0.16, 0.52, s) * cloudy);
}

float hash1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
