shader_type spatial;

uniform sampler2D skin_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D skin_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D moss_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fine_noise : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 skin_tint : source_color = vec3(0.62, 0.5, 0.42);
uniform vec3 bone_color : source_color = vec3(0.4, 0.34, 0.25);
uniform vec3 bone_stain : source_color = vec3(0.17, 0.11, 0.06);
uniform vec3 horn_color : source_color = vec3(0.13, 0.09, 0.06);
uniform vec3 moss_tint : source_color = vec3(0.27, 0.27, 0.16);
uniform float skin_brightness = 1.0;
uniform float skin_scale = 2.6;
uniform float fiber_stretch = 0.35;
uniform float relief_height = 0.007;

varying vec3 rest_position;

void vertex() {
	rest_position = vec3(UV.x, 1.0 - UV.y, UV2.x);
}

vec3 blend_weights(vec3 rest_normal) {
	vec3 weights = pow(abs(rest_normal), vec3(4.0));
	return weights / (weights.x + weights.y + weights.z);
}

vec4 on_three_sides(sampler2D picture, vec3 position, vec3 weights) {
	vec4 from_side = texture(picture, position.zy);
	vec4 from_top = texture(picture, position.xz);
	vec4 from_front = texture(picture, position.xy);
	return from_side * weights.x + from_top * weights.y + from_front * weights.z;
}

vec3 bumped_normal(vec3 normal, vec3 position, float height) {
	vec3 across = dFdx(position);
	vec3 along = dFdy(position);
	vec3 first = cross(along, normal);
	vec3 second = cross(normal, across);
	float area = dot(across, first);
	vec3 slope = sign(area) * (dFdx(height) * first + dFdy(height) * second);
	return normalize(abs(area) * normal - slope);
}

void fragment() {
	float light_reach = COLOR.r;
	float bone_share = COLOR.b;
	float horn_share = COLOR.a;
	vec3 rest_normal = normalize(cross(dFdx(rest_position), dFdy(rest_position)) + vec3(1e-7));
	vec3 weights = blend_weights(rest_normal);

	vec3 fiber_place = rest_position * vec3(skin_scale, skin_scale * fiber_stretch, skin_scale);
	vec3 hide = on_three_sides(skin_color, fiber_place, weights).rgb;
	vec3 hide_relief = on_three_sides(skin_normal, fiber_place * 1.7, weights).rgb;
	float coarse = on_three_sides(fine_noise, rest_position * 1.9, weights).r;
	float fine = on_three_sides(fine_noise, rest_position * vec3(9.0, 3.4, 9.0), weights).r;

	float hide_gray = dot(hide, vec3(0.3, 0.6, 0.1));
	vec3 skin = mix(vec3(hide_gray), hide, 0.8) * skin_tint * skin_brightness;
	skin *= mix(0.45, 1.6, smoothstep(0.25, 0.8, fine * 0.6 + coarse * 0.4));

	float stain = smoothstep(0.3, 0.75, coarse * 0.7 + (1.0 - light_reach) * 0.75);
	float pores = on_three_sides(fine_noise, rest_position * vec3(31.0, 17.0, 31.0), weights).r;
	float crack = smoothstep(0.56, 0.7, fine) * 0.55 + smoothstep(0.55, 0.75, pores) * 0.3;
	vec3 bone = mix(bone_color * mix(0.55, 1.2, pores), bone_stain, clamp(stain + crack, 0.0, 1.0));
	bone = mix(bone, horn_color * mix(0.5, 1.7, fine), horn_share);

	vec3 color = mix(skin, bone, bone_share);
	float moss_share = smoothstep(0.35, 0.65, COLOR.g + (coarse - 0.5) * 0.7);
	vec3 moss = on_three_sides(moss_color, rest_position * 2.2, weights).rgb * moss_tint;
	color = mix(color, moss, moss_share * 0.85);

	float shade = light_reach * light_reach;
	ALBEDO = color * mix(0.12, 1.0, shade);
	float relief = mix(fine * 0.6 + hide_relief.g * 0.8, fine * 0.5 + pores * 0.28, bone_share) + moss_share * fine * 1.4;
	NORMAL = bumped_normal(normalize(NORMAL), VERTEX, relief * relief_height);
	float skin_roughness = mix(0.5, 0.85, fine);
	ROUGHNESS = mix(mix(skin_roughness, 0.62, bone_share), 0.97, moss_share);
	SPECULAR = mix(0.35, 0.12, moss_share) * shade;
	AO = shade;
	AO_LIGHT_AFFECT = 0.35;
}
