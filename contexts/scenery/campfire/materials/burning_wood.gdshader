shader_type spatial;

uniform sampler2D wood_color : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 fire_center = vec3(0.0);
uniform float char_reach = 0.55;
uniform float glow_reach = 0.34;
uniform float glow_strength = 1.3;

varying vec3 world_position;

float hash(vec3 cell) {
	uvec3 whole_cell = uvec3(ivec3(cell) + ivec3(4096));
	uint mixed = whole_cell.x * 1597334677u ^ whole_cell.y * 3812015801u ^ whole_cell.z * 2798796415u;
	mixed = (mixed ^ (mixed >> 15u)) * 2246822519u;
	return float((mixed ^ (mixed >> 13u)) & 65535u) / 65535.0;
}

float noise(vec3 position) {
	vec3 cell = floor(position);
	vec3 inside = fract(position);
	vec3 blend = inside * inside * (3.0 - 2.0 * inside);
	float low_near = mix(hash(cell), hash(cell + vec3(1.0, 0.0, 0.0)), blend.x);
	float high_near = mix(hash(cell + vec3(0.0, 1.0, 0.0)), hash(cell + vec3(1.0, 1.0, 0.0)), blend.x);
	float low_far = mix(hash(cell + vec3(0.0, 0.0, 1.0)), hash(cell + vec3(1.0, 0.0, 1.0)), blend.x);
	float high_far = mix(hash(cell + vec3(0.0, 1.0, 1.0)), hash(cell + vec3(1.0)), blend.x);
	return mix(mix(low_near, high_near, blend.y), mix(low_far, high_far, blend.y), blend.z);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 from_fire = world_position - fire_center;
	float distance_to_fire = length(from_fire);
	float rough_edge = (noise(world_position * 22.0) - 0.5) * 0.18;
	float charred = 1.0 - smoothstep(char_reach * 0.6, char_reach, distance_to_fire + rough_edge);
	float heat = 1.0 - smoothstep(glow_reach * 0.45, glow_reach, distance_to_fire + rough_edge);
	float crack_noise = noise(world_position * 55.0) * 0.65 + noise(world_position * 120.0) * 0.35;
	float cracks = smoothstep(0.4, 0.62, crack_noise);
	float breathing = 0.65 + 0.35 * noise(world_position * 7.0 + vec3(0.0, -TIME * 0.7, TIME * 0.35));
	vec3 wood = texture(wood_color, UV).rgb;
	float ash = smoothstep(0.55, 0.8, noise(world_position * 34.0)) * charred;
	vec3 burnt = mix(wood * 0.07, vec3(0.16, 0.15, 0.14), ash * 0.5);
	ALBEDO = mix(wood * 1.5, burnt, charred);
	NORMAL_MAP = texture(wood_normal, UV).rgb;
	NORMAL_MAP_DEPTH = 1.4;
	ROUGHNESS = mix(0.85, 0.95, charred);
	SPECULAR = 0.25;
	float glow = heat * cracks * breathing;
	EMISSION = mix(vec3(0.9, 0.04, 0.0), vec3(1.0, 0.17, 0.012), glow) * glow * glow_strength;
}
