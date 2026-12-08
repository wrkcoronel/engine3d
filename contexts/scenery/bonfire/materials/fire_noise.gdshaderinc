float random_value_2d(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

float random_value_3d(vec3 cell) {
	return fract(sin(dot(cell, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

vec3 random_point_3d(vec3 cell) {
	vec3 mixed = vec3(
		dot(cell, vec3(127.1, 311.7, 74.7)),
		dot(cell, vec3(269.5, 183.3, 246.1)),
		dot(cell, vec3(113.5, 271.9, 124.6))
	);
	return fract(sin(mixed) * 43758.5453);
}

float value_noise_2d(vec2 point) {
	vec2 cell = floor(point);
	vec2 inside = fract(point);
	vec2 blend = inside * inside * (3.0 - 2.0 * inside);
	float bottom_left = random_value_2d(cell);
	float bottom_right = random_value_2d(cell + vec2(1.0, 0.0));
	float top_left = random_value_2d(cell + vec2(0.0, 1.0));
	float top_right = random_value_2d(cell + vec2(1.0, 1.0));
	float bottom = mix(bottom_left, bottom_right, blend.x);
	float top = mix(top_left, top_right, blend.x);
	return mix(bottom, top, blend.y);
}

vec2 random_gradient_2d(vec2 cell) {
	vec2 mixed = vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)));
	return fract(sin(mixed) * 43758.5453) * 2.0 - 1.0;
}

float gradient_noise_2d(vec2 point) {
	vec2 cell = floor(point);
	vec2 inside = fract(point);
	vec2 blend = inside * inside * inside * (inside * (inside * 6.0 - 15.0) + 10.0);
	float bottom_left = dot(random_gradient_2d(cell), inside);
	float bottom_right = dot(random_gradient_2d(cell + vec2(1.0, 0.0)), inside - vec2(1.0, 0.0));
	float top_left = dot(random_gradient_2d(cell + vec2(0.0, 1.0)), inside - vec2(0.0, 1.0));
	float top_right = dot(random_gradient_2d(cell + vec2(1.0, 1.0)), inside - vec2(1.0, 1.0));
	float bottom = mix(bottom_left, bottom_right, blend.x);
	float top = mix(top_left, top_right, blend.x);
	float centered = mix(bottom, top, blend.y);
	return clamp(centered + 0.5, 0.0, 1.0);
}

float layered_noise_2d(vec2 point) {
	mat2 layer_turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	float total = 0.0;
	float amplitude = 0.5;
	float amplitude_sum = 0.0;
	vec2 sample_point = layer_turn * point;
	for (int layer = 0; layer < 4; layer++) {
		total += gradient_noise_2d(sample_point) * amplitude;
		amplitude_sum += amplitude;
		sample_point = layer_turn * sample_point * 2.03 + vec2(17.3, 9.1);
		amplitude *= 0.5;
	}
	return total / amplitude_sum;
}

float value_noise_3d(vec3 point) {
	vec3 cell = floor(point);
	vec3 inside = fract(point);
	vec3 blend = inside * inside * (3.0 - 2.0 * inside);
	float bottom_front = mix(random_value_3d(cell), random_value_3d(cell + vec3(1.0, 0.0, 0.0)), blend.x);
	float bottom_back = mix(random_value_3d(cell + vec3(0.0, 0.0, 1.0)), random_value_3d(cell + vec3(1.0, 0.0, 1.0)), blend.x);
	float top_front = mix(random_value_3d(cell + vec3(0.0, 1.0, 0.0)), random_value_3d(cell + vec3(1.0, 1.0, 0.0)), blend.x);
	float top_back = mix(random_value_3d(cell + vec3(0.0, 1.0, 1.0)), random_value_3d(cell + vec3(1.0, 1.0, 1.0)), blend.x);
	float bottom = mix(bottom_front, bottom_back, blend.z);
	float top = mix(top_front, top_back, blend.z);
	return mix(bottom, top, blend.y);
}

vec2 cell_pattern_3d(vec3 point) {
	vec3 cell = floor(point);
	vec3 inside = fract(point);
	float nearest_distance = 8.0;
	float second_distance = 8.0;
	float nearest_identity = 0.0;
	for (int step_x = -1; step_x <= 1; step_x++) {
		for (int step_y = -1; step_y <= 1; step_y++) {
			for (int step_z = -1; step_z <= 1; step_z++) {
				vec3 neighbour = vec3(float(step_x), float(step_y), float(step_z));
				vec3 feature = neighbour + random_point_3d(cell + neighbour);
				float feature_distance = length(feature - inside);
				if (feature_distance < nearest_distance) {
					second_distance = nearest_distance;
					nearest_distance = feature_distance;
					nearest_identity = random_value_3d(cell + neighbour);
				} else if (feature_distance < second_distance) {
					second_distance = feature_distance;
				}
			}
		}
	}
	return vec2(second_distance - nearest_distance, nearest_identity);
}
