// What the surface of a pool is doing, for everyone who needs to know: the water itself, what lies under it, and the walls it throws light on.
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform float waves = 0.10;
uniform float wave_scale = 0.45;

// How the surface slopes at `p`: long waves, middling ones and small ones, none of them going the same way.
vec2 slopes(vec2 p, float blur) {
	vec2 a = textureLod(ripples, p * wave_scale + vec2(TIME * 0.013, TIME * 0.009), blur).rg - 0.5;
	vec2 b = textureLod(ripples, p.yx * wave_scale * 0.6 - vec2(TIME * 0.008, TIME * 0.014), blur).rg - 0.5;
	return (a + b.yx) * waves;
}

// Sunlight through a wavy surface gathers where the surface is hollow and spreads where it's humped. How much, `deep` metres on: 1 is even.
float gathered(vec2 p, float deep) {
	const float STEP = 0.05; float blur = clamp(0.6 + deep * 0.55, 0.6, 2.6); vec2 o = slopes(p, blur);
	vec2 far = slopes(p + vec2(STEP), blur) - o;       // (one look along the diagonal does for both ways)
	float k = 1.0 + (far.x + far.y) / STEP * deep * 0.25;
	return clamp(1.0 / max(k, 0.30), 0.45, 2.6);
}
