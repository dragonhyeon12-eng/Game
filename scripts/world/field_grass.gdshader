shader_type spatial;
// OPEN SPACE's fields: grass everywhere you look. The same few tiles of tufts follow the camera around; each
// tuft finds its own ground height in a height map of the hills, stays off the road and the tarmac (a mask), and
// shrinks into the ground at the edge of what's drawn, so there's never a line where the grass stops.
// Otherwise the same as foliage.gdshader: it leans in the wind that isn't blowing, and every blade shivers.
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 albedo : source_color = vec4(1.0);
uniform float alpha_cut = 0.45;
uniform float roughness = 0.75;
uniform float wind = 1.0;
uniform float sway_height = 1.15;
uniform float sway = 0.03;
uniform float flutter = 0.006;
uniform vec3 backlight_color : source_color = vec3(0.32, 0.38, 0.12);
uniform float tint_vary = 0.12;

uniform sampler2D height_tex : filter_linear, repeat_disable;   // the hills' heights at their grid points
uniform vec4 height_rect;          // world x, z of the first grid point; world size spanned by the grid (x, z)
uniform vec2 height_texels;
uniform sampler2D mask_tex : filter_linear, repeat_disable;     // 1 where grass grows (0 all round the edge)
uniform vec4 mask_rect;            // world x, z of the mask's corner; world size (x, z)
uniform float reach = 60.0;        // how far out the grass is drawn

varying float v_vary;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	// where this tuft stands
	vec2 ht = (origin.xz - height_rect.xy) / height_rect.zw;
	float h = max(texture(height_tex, (ht * (height_texels - 1.0) + 0.5) / height_texels).r, 0.0) - 0.06;
	float m = texture(mask_tex, (origin.xz - mask_rect.xy) / mask_rect.zw).r;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	float d = distance(origin.xz, cam.xz);
	float keep = smoothstep(0.3, 0.7, m) * (1.0 - smoothstep(reach * 0.7, reach, d));
	// the tiles repeat: break the pattern up by place (a few gaps, sizes that vary)
	keep *= step(0.05, hash(origin.xz * 0.731)) * (0.75 + 0.5 * hash(origin.xz * 1.37 + 3.1));

	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float phase = dot(origin.xz, vec2(0.137, 0.211));
	float bend = pow(clamp(VERTEX.y / sway_height, 0.0, 1.0), 1.6);
	float gust = sin(TIME * 0.83 + phase) * 0.6 + sin(TIME * 1.71 + phase * 1.7) * 0.28 + sin(TIME * 0.27 + phase * 0.4) * 0.5;
	vec3 lean = vec3(1.0, 0.0, 0.35) * (gust * 0.5 + 0.55) * sway * bend * wind;
	float f = sin(TIME * 5.3 + wp.x * 2.1 + wp.z * 1.7 + VERTEX.y * 3.1) + sin(TIME * 7.9 + wp.z * 3.3 - wp.y * 2.0) * 0.6;
	vec3 shiver = vec3(f, f * 0.6, -f * 0.8) * flutter * wind * (0.35 + bend);
	mat3 inv = inverse(mat3(MODEL_MATRIX[0].xyz, MODEL_MATRIX[1].xyz, MODEL_MATRIX[2].xyz));
	VERTEX = VERTEX * keep + inv * ((lean + shiver) * keep + vec3(0.0, h, 0.0));
	v_vary = hash(origin.xz * 0.37) - 0.5;
}

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	ALBEDO = t.rgb * albedo.rgb * (1.0 + v_vary * tint_vary * vec3(0.6, 1.0, 0.4));
	ALPHA = t.a * albedo.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	ROUGHNESS = roughness;
	SPECULAR = 0.3;
	BACKLIGHT = backlight_color;
}
