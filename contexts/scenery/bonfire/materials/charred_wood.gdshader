shader_type spatial;

uniform vec3 charred_color : source_color = vec3(0.07, 0.055, 0.045);
uniform vec3 ember_color : source_color = vec3(1.0, 0.3, 0.05);
uniform float ember_energy = 5.0;
uniform float vein_width = 0.07;
uniform float glowing_height = 1.3;

varying vec3 local_position;

float random_value(vec3 cell) {
	return fract(sin(dot(cell, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

float value_noise(vec3 point) {
	vec3 cell = floor(point);
	vec3 inside = fract(point);
	vec3 blend = inside * inside * (3.0 - 2.0 * inside);
	float bottom_front = mix(random_value(cell), random_value(cell + vec3(1.0, 0.0, 0.0)), blend.x);
	float bottom_back = mix(random_value(cell + vec3(0.0, 0.0, 1.0)), random_value(cell + vec3(1.0, 0.0, 1.0)), blend.x);
	float top_front = mix(random_value(cell + vec3(0.0, 1.0, 0.0)), random_value(cell + vec3(1.0, 1.0, 0.0)), blend.x);
	float top_back = mix(random_value(cell + vec3(0.0, 1.0, 1.0)), random_value(cell + vec3(1.0, 1.0, 1.0)), blend.x);
	float bottom = mix(bottom_front, bottom_back, blend.z);
	float top = mix(top_front, top_back, blend.z);
	return mix(bottom, top, blend.y);
}

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	float crack_noise = value_noise(local_position * 9.0);
	float vein = 1.0 - smoothstep(0.0, vein_width, abs(crack_noise - 0.5));
	float heat = 1.0 - smoothstep(0.1, glowing_height, local_position.y);
	float pulse = 0.75 + 0.25 * sin(TIME * 3.0 + crack_noise * 12.0);
	float glow = vein * heat * pulse;
	ALBEDO = charred_color;
	ROUGHNESS = 1.0;
	EMISSION = ember_color * ember_energy * glow;
}
