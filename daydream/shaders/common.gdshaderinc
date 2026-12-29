// What every surface here shares. The pictures already hold their light (Blender, tools/bake), in screen colours, so nothing is lit here.
// `haze` is the far colour of the air.
global uniform vec4 haze;         // rgb, 1 / distance
global uniform float dusk;        // 0 day .. 1 evening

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

float hash1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
