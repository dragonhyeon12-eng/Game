// THE DESTINATION: a thread of light between memories. Faint, with brighter beads of light running along it.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.86, 0.72);
uniform float intensity = 1.0;
uniform float speed = 0.12;
uniform float seed = 0.0;
uniform float fade = 1.0;

void fragment() {
	float along = UV.x;
	float bead = smoothstep(0.965, 1.0, fract(along * 3.0 - TIME * speed + seed)) * 4.0;
	float shimmer = 0.85 + 0.15 * sin(TIME * 1.7 + along * 40.0 + seed * 9.0);
	ALBEDO = color * intensity * (0.55 * shimmer + bead) * fade;
}
