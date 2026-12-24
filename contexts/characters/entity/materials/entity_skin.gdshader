shader_type spatial;

uniform vec3 base_color : source_color = vec3(0.1);
uniform sampler2D surface_noise : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float texture_scale = 1.3;
uniform float bump_height = 0.02;
uniform float lowest_roughness = 0.42;
uniform float highest_roughness = 0.95;

varying vec3 rest_position;
varying vec3 rest_normal;

void vertex() {
	rest_position = CUSTOM0.xyz;
	rest_normal = CUSTOM1.xyz;
}

float relief_at(vec3 position, vec3 weights) {
	float from_side = texture(surface_noise, position.zy).r;
	float from_top = texture(surface_noise, position.xz).r;
	float from_front = texture(surface_noise, position.xy).r;
	return dot(vec3(from_side, from_top, from_front), weights);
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
	vec3 weights = pow(abs(normalize(rest_normal)), vec3(4.0));
	weights /= weights.x + weights.y + weights.z;
	float coarse = relief_at(rest_position * texture_scale, weights);
	float fine = relief_at(rest_position * texture_scale * 4.3, weights);
	float relief = coarse * 0.75 + fine * 0.25;
	ALBEDO = base_color * mix(0.35, 1.9, smoothstep(0.25, 0.8, relief));
	ROUGHNESS = mix(lowest_roughness, highest_roughness, relief);
	SPECULAR = 0.12;
	NORMAL = bumped_normal(normalize(NORMAL), VERTEX, relief * bump_height);
}
