float house_hash(vec3 point) {
	vec3 mixed = fract(point * 0.1031);
	mixed += dot(mixed, mixed.zyx + 31.32);
	return fract((mixed.x + mixed.y) * mixed.z);
}

float house_value_noise(vec3 point) {
	vec3 cell = floor(point);
	vec3 inside = fract(point);
	vec3 blend = inside * inside * (3.0 - 2.0 * inside);
	float corner_000 = house_hash(cell);
	float corner_100 = house_hash(cell + vec3(1.0, 0.0, 0.0));
	float corner_010 = house_hash(cell + vec3(0.0, 1.0, 0.0));
	float corner_110 = house_hash(cell + vec3(1.0, 1.0, 0.0));
	float corner_001 = house_hash(cell + vec3(0.0, 0.0, 1.0));
	float corner_101 = house_hash(cell + vec3(1.0, 0.0, 1.0));
	float corner_011 = house_hash(cell + vec3(0.0, 1.0, 1.0));
	float corner_111 = house_hash(cell + vec3(1.0, 1.0, 1.0));
	float low_front = mix(corner_000, corner_100, blend.x);
	float low_back = mix(corner_001, corner_101, blend.x);
	float high_front = mix(corner_010, corner_110, blend.x);
	float high_back = mix(corner_011, corner_111, blend.x);
	float low = mix(low_front, low_back, blend.z);
	float high = mix(high_front, high_back, blend.z);
	return mix(low, high, blend.y);
}

float house_layered_noise(vec3 point) {
	float total = 0.0;
	float weight = 0.5;
	vec3 sample_point = point;
	for (int layer = 0; layer < 4; layer++) {
		total += house_value_noise(sample_point) * weight;
		sample_point = sample_point * 2.03 + vec3(1.7, 9.2, 4.1);
		weight *= 0.5;
	}
	return total / 0.9375;
}

float house_along_wall(vec3 local_position, vec3 local_normal) {
	if (abs(local_normal.x) > 0.5) {
		return local_position.z;
	}
	return local_position.x;
}
