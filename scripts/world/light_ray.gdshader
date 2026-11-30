// A shaft of light (from the white doorway): bright at its root, soft at its edges, fading out along its length.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.97, 0.92);
uniform float intensity = 0.35;
uniform float seed = 0.0;
uniform float fade = 1.0;

void fragment() {
	float along = UV.y;                       // 0 at the door, 1 far away
	float across = abs(UV.x * 2.0 - 1.0);
	float a = pow(1.0 - along, 2.2) * pow(1.0 - across, 1.6);
	float drift = 0.8 + 0.2 * sin(TIME * 0.6 + seed * 5.0 + along * 3.0);
	ALBEDO = color * intensity * a * drift * fade;
}
