shader_type spatial;

#include "res://contexts/characters/player/arms/materials/arm_light.gdshaderinc"

uniform sampler2D skin_color : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D skin_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D skin_masks : filter_linear_mipmap_anisotropic;
uniform float brightness = 1.0;
uniform float relief = 1.0;

void fragment() {
	vec3 masks = texture(skin_masks, UV).rgb;
	float light_reach = masks.r;
	vec3 color = texture(skin_color, UV).rgb * brightness;
	vec3 deep_shade = pow(color, vec3(1.35, 1.8, 1.9));
	ALBEDO = mix(deep_shade * 0.5, color, light_reach);
	NORMAL_MAP = texture(skin_normal, UV).rgb;
	NORMAL_MAP_DEPTH = relief;
	ROUGHNESS = masks.g;
	SPECULAR = 0.4 * light_reach;
	AO = light_reach;
	AO_LIGHT_AFFECT = 0.3;
}

void light() {
	vec3 incoming = softened_light(LIGHT_COLOR, ATTENUATION);
	float facing = dot(NORMAL, LIGHT);
	float lit = max(facing, 0.0);
	float wrapped = max((facing + 0.18) / 1.18, 0.0);
	vec3 bleeding = vec3(1.0, 0.42, 0.3) * max(wrapped - lit, 0.0);
	DIFFUSE_LIGHT += incoming * (vec3(lit) + bleeding) / PI;
	float shine = highlight(NORMAL, LIGHT, VIEW, ROUGHNESS);
	SPECULAR_LIGHT += incoming * shine * lit * SPECULAR_AMOUNT * SURFACE_REFLECTANCE;
}
