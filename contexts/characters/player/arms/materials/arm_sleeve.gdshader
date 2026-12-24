shader_type spatial;

#include "res://contexts/characters/player/arms/materials/arm_light.gdshaderinc"

uniform sampler2D fabric : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stains : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 cloth_color : source_color = vec3(0.085, 0.092, 0.096);
uniform vec3 worn_color : source_color = vec3(0.165, 0.168, 0.16);
uniform vec3 dirt_color : source_color = vec3(0.15, 0.115, 0.085);
uniform float fabric_scale = 34.0;
uniform float relief = 0.8;

varying vec3 rest_position;

void vertex() {
	rest_position = vec3(UV.x, 1.0 - UV.y, UV2.x);
}

void fragment() {
	vec3 across = dFdx(rest_position);
	vec3 along = dFdy(rest_position);
	vec3 rest_normal = normalize(cross(across, along) + vec3(1e-9));
	float side_share = smoothstep(0.35, 0.65, abs(rest_normal.x));
	vec2 from_side = rest_position.zy;
	vec2 from_top = rest_position.zx;
	vec3 weave = mix(texture(fabric, from_top * fabric_scale), texture(fabric, from_side * fabric_scale), side_share).rgb;
	float stain = mix(texture(stains, from_top * 3.1), texture(stains, from_side * 3.1), side_share).r;
	float light_reach = COLOR.r;

	vec2 slope = (weave.rg - 0.5) * relief;
	vec2 step_across = mix(dFdx(from_top), dFdx(from_side), side_share);
	vec2 step_along = mix(dFdy(from_top), dFdy(from_side), side_share);
	float reach = max(length(step_across) + length(step_along), 1e-6);
	vec2 on_screen = vec2(dot(slope, step_across), dot(slope, step_along)) * 2.0 / reach;
	vec3 view_across = normalize(dFdx(VERTEX) + vec3(1e-9));
	vec3 view_along = normalize(dFdy(VERTEX) + vec3(1e-9));
	NORMAL = normalize(NORMAL + view_across * on_screen.x + view_along * on_screen.y);

	float ridge = smoothstep(0.75, 1.0, light_reach);
	vec3 color = mix(cloth_color, worn_color, ridge * smoothstep(0.4, 0.75, stain) * 0.6);
	color = mix(color, dirt_color, smoothstep(0.48, 0.85, 1.0 - stain) * 0.55);
	ALBEDO = color * mix(0.45, 1.25, weave.b) * mix(0.25, 1.0, light_reach);
	ROUGHNESS = 0.93;
	SPECULAR = 0.2 * light_reach;
	AO = light_reach;
	AO_LIGHT_AFFECT = 0.35;
}

void light() {
	vec3 incoming = softened_light(LIGHT_COLOR, ATTENUATION);
	float facing = dot(NORMAL, LIGHT);
	float lit = max(facing, 0.0);
	float wrapped = max((facing + 0.08) / 1.08, 0.0);
	vec3 bleeding = vec3(1.0) * max(wrapped - lit, 0.0);
	DIFFUSE_LIGHT += incoming * (vec3(lit) + bleeding) / PI;
	float shine = highlight(NORMAL, LIGHT, VIEW, ROUGHNESS);
	SPECULAR_LIGHT += incoming * shine * lit * SPECULAR_AMOUNT * SURFACE_REFLECTANCE;
}
