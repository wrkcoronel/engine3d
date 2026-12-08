shader_type spatial;
render_mode cull_back;

uniform sampler2D litter_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter_roughness : hint_roughness_gray, filter_linear_mipmap, repeat_enable;
uniform sampler2D litter_occlusion : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float meters_per_tile = 3.4;
uniform vec3 litter_tint : source_color = vec3(0.78, 0.66, 0.54);
uniform vec3 moss_color : source_color = vec3(0.3, 0.33, 0.12);
uniform float moss_cover : hint_range(0.0, 1.0) = 0.22;
uniform vec2 half_size = vec2(35.0, 35.0);
uniform float ragged_edge_width = 10.0;
uniform vec3 field_soil_color : source_color = vec3(0.05, 0.04, 0.03);

varying vec3 local_position;

float random_value(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

float smooth_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 inside = fract(point);
	vec2 blend = inside * inside * (3.0 - 2.0 * inside);
	float bottom = mix(random_value(cell), random_value(cell + vec2(1.0, 0.0)), blend.x);
	float top = mix(random_value(cell + vec2(0.0, 1.0)), random_value(cell + vec2(1.0, 1.0)), blend.x);
	return mix(bottom, top, blend.y);
}

const float TURN_ANGLE = 2.1;

mat2 turn_matrix() {
	return mat2(vec2(cos(TURN_ANGLE), sin(TURN_ANGLE)), vec2(-sin(TURN_ANGLE), cos(TURN_ANGLE)));
}

vec2 turned_uv(vec2 uv) {
	return turn_matrix() * uv * 0.83 + vec2(0.37, 0.61);
}

vec3 turned_back_normal(vec3 encoded_normal) {
	vec2 slope = encoded_normal.xy * 2.0 - 1.0;
	vec2 turned_slope = slope * turn_matrix();
	return vec3(turned_slope * 0.5 + 0.5, encoded_normal.z);
}

float edge_amount(vec2 point) {
	vec2 distance_to_edge = half_size - abs(point);
	float nearest_edge = min(distance_to_edge.x, distance_to_edge.y);
	float wobble = random_value(floor(point * 1.5)) * 0.5;
	return clamp(nearest_edge / ragged_edge_width - wobble, 0.0, 1.0);
}

void vertex() {
	local_position = VERTEX;
	vec3 east = vec3(1.0, 0.0, 0.0);
	TANGENT = normalize(east - NORMAL * dot(NORMAL, east));
	BINORMAL = normalize(cross(TANGENT, NORMAL));
}

void fragment() {
	vec2 point = local_position.xz;
	vec2 first_uv = point / meters_per_tile;
	vec2 second_uv = turned_uv(first_uv);
	float patch_noise = smooth_noise(point * 0.18);
	float second_amount = smoothstep(0.35, 0.65, patch_noise);
	vec3 first_color = texture(litter_color, first_uv).rgb;
	vec3 second_color = texture(litter_color, second_uv).rgb;
	vec3 first_normal = texture(litter_normal, first_uv).rgb;
	vec3 second_normal = turned_back_normal(texture(litter_normal, second_uv).rgb);
	float first_rough = texture(litter_roughness, first_uv).r;
	float second_rough = texture(litter_roughness, second_uv).r;
	float first_occlusion = texture(litter_occlusion, first_uv).r;
	float second_occlusion = texture(litter_occlusion, second_uv).r;
	float shade = mix(0.8, 1.1, smooth_noise(point * 0.5 + vec2(9.0, 3.0)));
	vec3 litter = mix(first_color, second_color, second_amount) * litter_tint * shade;
	float moss_patch = smooth_noise(point * 0.32 + vec2(41.0, 7.0));
	float moss_detail = smooth_noise(point * 3.1);
	float moss_start = 1.0 - moss_cover;
	float moss_amount = smoothstep(moss_start, moss_start + 0.12, moss_patch * 0.8 + moss_detail * 0.2);
	litter = mix(litter, moss_color * shade, moss_amount * 0.85);
	float forest_amount = edge_amount(point);
	ALBEDO = mix(field_soil_color, litter, forest_amount);
	NORMAL_MAP = mix(first_normal, second_normal, second_amount);
	NORMAL_MAP_DEPTH = forest_amount;
	float texture_rough = mix(first_rough, second_rough, second_amount);
	ROUGHNESS = mix(0.88, 1.0, texture_rough);
	SPECULAR = 0.15;
	AO = mix(first_occlusion, second_occlusion, second_amount);
	AO_LIGHT_AFFECT = 0.4;
}
