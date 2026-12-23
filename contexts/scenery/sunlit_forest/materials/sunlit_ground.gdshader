shader_type spatial;

uniform sampler2D ground_plants_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_plants_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_plants_occlusion_roughness_height : filter_linear_mipmap, repeat_enable;
uniform sampler2D ground_mossy_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_mossy_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_mossy_occlusion_roughness_height : filter_linear_mipmap, repeat_enable;
uniform sampler2D ground_leaves_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_leaves_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_leaves_occlusion_roughness_height : filter_linear_mipmap, repeat_enable;
uniform sampler2D trail_distance : filter_linear, repeat_disable;
uniform float trail_range = 8.0;
uniform vec2 area_size = vec2(180.0);
uniform float trail_half_width = 1.0;

varying vec2 ground_position;

float hash(vec2 cell) {
	uvec2 whole_cell = uvec2(ivec2(cell) + ivec2(4096));
	uint mixed = whole_cell.x * 1597334677u ^ whole_cell.y * 3812015801u;
	mixed = (mixed ^ (mixed >> 15u)) * 2246822519u;
	mixed ^= mixed >> 13u;
	return float(mixed & 65535u) / 65535.0;
}

float value_noise(vec2 position) {
	vec2 cell = floor(position);
	vec2 inside = fract(position);
	vec2 smooth_step = inside * inside * (3.0 - 2.0 * inside);
	float top = mix(hash(cell), hash(cell + vec2(1.0, 0.0)), smooth_step.x);
	float bottom = mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), smooth_step.x);
	return mix(top, bottom, smooth_step.y);
}

float layered_noise(vec2 position) {
	return value_noise(position) * 0.6 + value_noise(position * 2.7) * 0.28 + value_noise(position * 7.1) * 0.12;
}

void vertex() {
	ground_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 trail_uv = ground_position / area_size + 0.5;
	float distance_to_trail = texture(trail_distance, trail_uv).r * trail_range;
	float edge_wobble = (layered_noise(ground_position * 0.9) - 0.5) * 1.3;
	float trail_share = 1.0 - smoothstep(trail_half_width - 0.35, trail_half_width + 0.65, distance_to_trail + edge_wobble);

	vec2 leaves_uv = ground_position / 2.2;
	vec2 mossy_uv = ground_position / 2.6;
	vec2 plants_uv = ground_position / 3.1;

	vec3 leaves = texture(ground_leaves_color, leaves_uv).rgb;
	vec3 mossy = texture(ground_mossy_color, mossy_uv).rgb;
	vec3 plants = texture(ground_plants_color, plants_uv).rgb;
	vec3 leaves_data = texture(ground_leaves_occlusion_roughness_height, leaves_uv).rgb;
	vec3 mossy_data = texture(ground_mossy_occlusion_roughness_height, mossy_uv).rgb;
	vec3 plants_data = texture(ground_plants_occlusion_roughness_height, plants_uv).rgb;

	float moss_patch = smoothstep(0.42, 0.62, layered_noise(ground_position * 0.32) + (mossy_data.b - 0.5) * 0.25);
	float greenness = plants.g - plants.r;
	float bare_dirt = 1.0 - smoothstep(-0.06, 0.0, greenness);
	float fallen_leaves = smoothstep(0.46, 0.66, layered_noise(ground_position * 0.6 + 40.0) + (leaves_data.b - 0.5) * 0.4);
	float dirt_share = trail_share * bare_dirt * (1.0 - fallen_leaves);

	float leaves_gray = dot(leaves, vec3(0.3, 0.6, 0.1));
	float plants_gray = dot(plants, vec3(0.3, 0.6, 0.1));
	vec3 forest_color = mix(mix(vec3(leaves_gray), leaves, 0.7) * vec3(1.05, 1.02, 0.8), mossy * vec3(0.72, 0.78, 0.45), moss_patch);
	vec3 trail_leaves = mix(vec3(leaves_gray), leaves, 0.65) * vec3(2.1, 1.85, 1.4);
	vec3 dirt = mix(vec3(plants_gray), plants, 0.5) * vec3(2.1, 1.85, 1.4);
	vec3 trail_color = mix(trail_leaves, dirt, dirt_share);
	vec3 color = mix(forest_color, trail_color, trail_share);

	vec3 forest_normal = mix(texture(ground_leaves_normal, leaves_uv).rgb, texture(ground_mossy_normal, mossy_uv).rgb, moss_patch);
	vec3 trail_normal = mix(texture(ground_leaves_normal, leaves_uv).rgb, texture(ground_plants_normal, plants_uv).rgb, dirt_share);
	vec3 forest_data = mix(leaves_data, mossy_data, moss_patch);
	vec3 trail_data = mix(leaves_data, plants_data, dirt_share);
	vec3 surface_data = mix(forest_data, trail_data, trail_share);

	float broad_shade = mix(0.78, 1.15, layered_noise(ground_position * 0.13));
	ALBEDO = color * broad_shade;
	NORMAL_MAP = mix(forest_normal, trail_normal, trail_share);
	NORMAL_MAP_DEPTH = 1.4;
	ROUGHNESS = clamp(surface_data.g, 0.55, 1.0);
	SPECULAR = 0.25;
	AO = surface_data.r;
	AO_LIGHT_AFFECT = 0.4;
}
