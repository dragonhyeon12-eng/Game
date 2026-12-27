// LOW graphics' one shader for everything that stands still (see fast_look.gd). It gives the look the ordinary
// materials give, for a fraction of the work per pixel:
//  - textures are projected from one side only, the way a face points, instead of blended from three
//    (on a box's face the other two always counted for nothing)
//  - lamps that don't change are read from a painted map (lamp_bake.gd) rather than worked out per lamp
//  - real lights (the sun, a torch, a flickering lamp) are shaded simply, without highlights
// One shader for all of it also means one thing for the graphics driver to compile, not twenty.

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D mottle_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform int project = 0;              // 0: the mesh's own UVs; 1: projected in the world; 2: projected on the model
uniform vec3 uv_scale = vec3(1.0);
uniform vec3 uv_offset = vec3(0.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.85;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float normal_scale = 1.0;
uniform bool has_albedo = false;
uniform bool has_normal = false;
uniform bool has_rough = false;
uniform bool tinted = false;          // take each copy's own colour
uniform float mottle = 0.0;           // plain paint: gentle unevenness

#include "res://scripts/render/lamp_map.gdshaderinc"

varying vec3 proj;
varying vec3 proj_n;
varying vec3 world;
varying vec3 tint;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tint = tinted ? COLOR.rgb : vec3(1.0);
	if (project > 0) {
		vec3 n = project == 1 ? normalize(MODEL_NORMAL_MATRIX * NORMAL) : NORMAL;
		proj_n = n;
		proj = ((project == 1 ? world : VERTEX) * uv_scale + uv_offset) * vec3(1.0, -1.0, 1.0);
		vec3 a = abs(n);
		vec3 t = vec3(a.y + a.z, 0.0, -a.x);
		vec3 b = vec3(0.0, a.x + a.z, -a.y);
		if (project == 1) {
			t = (inverse(MODEL_NORMAL_MATRIX) * normalize(t));
			b = (inverse(MODEL_NORMAL_MATRIX) * normalize(b));
		}
		TANGENT = normalize(t);
		BINORMAL = normalize(b);
	} else {
		UV = UV * uv_scale.xy + uv_offset.xy;
	}
}

void fragment() {
	vec2 uv = UV;
	if (project > 0) {
		vec3 a = abs(proj_n);
		uv = a.y > a.x && a.y > a.z ? proj.xz : (a.x > a.z ? vec2(-proj.z, proj.y) : proj.xy);
	}
	vec3 c = albedo.rgb * tint;
	if (has_albedo) {
		c *= texture(albedo_tex, uv).rgb;
	}
	if (mottle > 0.0) {
		vec3 a = abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec2 m = a.y > a.x && a.y > a.z ? world.xz : (a.x > a.z ? world.zy : world.xy);
		c *= 1.0 + mottle * (texture(mottle_tex, m * 0.2).r - 0.5);
	}
	vec3 n = NORMAL;
	if (has_normal) {
		vec2 t = (texture(normal_tex, uv).rg * 2.0 - 1.0) * normal_scale;
		n = normalize(TANGENT * t.x + BINORMAL * t.y + NORMAL * sqrt(max(1.0 - dot(t, t), 0.0)));
		NORMAL = n;
	}
	ALBEDO = c;
	METALLIC = metallic;
	ROUGHNESS = has_rough ? roughness * texture(rough_tex, uv).g : roughness;
	if (lamps) {
		vec3 shine;
		vec3 light = lamp_light_shine(world, (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz, (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz, ROUGHNESS, shine);
		EMISSION = lamp_glow(c, light * (1.0 - metallic), shine * mix(vec3(1.0), c * 25.0, metallic), OUTPUT_IS_SRGB);
	}
}
