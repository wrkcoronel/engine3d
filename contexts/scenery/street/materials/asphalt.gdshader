shader_type spatial;

uniform sampler2D asphalt_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_occlusion_roughness : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float texture_size = 4.04;
uniform vec3 paint_color : source_color = vec3(0.62, 0.42, 0.08);
uniform float dash_length = 3.0;
uniform float dash_period = 7.0;
uniform float paint_half_width = 0.06;
instance uniform float half_width = 3.4;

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

void fragment() {
	float edge_distance = half_width - abs(UV.x);
	float broken_edge = edge_distance - layered_noise(UV * 1.6) * 0.75;
	if (broken_edge < 0.0) {
		discard;
	}
	vec2 surface_uv = UV / texture_size;
	vec3 color = texture(asphalt_color, surface_uv).rgb;
	vec3 surface_data = texture(asphalt_occlusion_roughness, surface_uv).rgb;

	float along_dash = mod(UV.y, dash_period);
	float inside_dash = smoothstep(0.0, 0.04, along_dash) * (1.0 - smoothstep(dash_length, dash_length + 0.04, along_dash));
	float inside_line = 1.0 - smoothstep(paint_half_width, paint_half_width + 0.015, abs(UV.x));
	float worn_away = smoothstep(0.35, 0.6, layered_noise(UV * 5.0) * 0.6 + color.r * 0.9);
	float paint = inside_dash * inside_line * worn_away * 0.8;

	float dirt = (1.0 - smoothstep(0.0, 0.9, broken_edge)) * 0.6;
	float broad_shade = mix(0.75, 1.1, layered_noise(UV * 0.22));
	vec3 road_color = mix(color * broad_shade, vec3(0.05, 0.038, 0.024), dirt);
	ALBEDO = mix(road_color, paint_color, paint);
	NORMAL_MAP = texture(asphalt_normal, surface_uv).rgb;
	NORMAL_MAP_DEPTH = 1.2;
	float damp = smoothstep(0.5, 0.7, layered_noise(UV * 0.45 + 30.0));
	ROUGHNESS = surface_data.g * mix(1.0, 0.55, damp);
	SPECULAR = 0.45;
	AO = surface_data.r;
	AO_LIGHT_AFFECT = 0.3;
}
