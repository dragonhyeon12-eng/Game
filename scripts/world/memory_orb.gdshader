// THE DESTINATION: a glass sphere with a memory inside it. The picture is seen as if through a lens - it always
// faces you and bulges toward the rim - under a clear glass skin: a rainbow film at the edges, a bright highlight,
// the faint colour of the world it holds.
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque, specular_disabled, shadows_disabled;

uniform sampler2D memory : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint : source_color = vec3(0.8, 0.85, 1.0);
uniform float glow = 1.0;
uniform float seed = 0.0;
uniform float fade = 1.0;          // the whole sphere, for fading memories out

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float facing = clamp(dot(n, v), 0.0, 1.0);
	float fres = pow(1.0 - facing, 3.0);
	// the picture, through the lens
	vec2 p = n.xy;
	float r = length(p);
	vec2 uv = p * (0.6 + 0.28 * r * r);
	uv += vec2(sin(TIME * 0.05 + seed), cos(TIME * 0.043 + seed * 1.7)) * 0.025;
	uv = vec2(uv.x, -uv.y) * 0.5 + 0.5;
	vec3 img = texture(memory, uv).rgb;
	float inner_fade = 1.0 - smoothstep(0.55, 0.98, r);
	vec3 inner = img * glow * (0.45 + 0.75 * facing) * inner_fade;
	// thin-film iridescence round the edge
	vec3 irid = 0.5 + 0.5 * cos(6.2831 * (fres * 1.4 + vec3(0.0, 0.33, 0.67) + seed * 0.13));
	vec3 rim = mix(vec3(1.0, 0.97, 0.94), irid, 0.65) * fres * 1.6;
	// a window of light in the glass
	vec3 L = normalize(vec3(-0.45, 0.55, 0.7));
	float spec = pow(max(dot(reflect(-L, n), v), 0.0), 90.0) * 2.2;
	float spec2 = pow(max(dot(reflect(-normalize(vec3(0.5, -0.2, 0.8)), n), v), 0.0), 30.0) * 0.25;
	vec3 col = inner + rim + vec3(spec + spec2) + tint * (fres * 0.7 + 0.05);
	ALBEDO = vec3(0.0);
	EMISSION = col * fade;
	ALPHA = clamp(0.25 + 0.7 * inner_fade * facing + fres * 0.6 + spec, 0.0, 1.0) * fade;
}
