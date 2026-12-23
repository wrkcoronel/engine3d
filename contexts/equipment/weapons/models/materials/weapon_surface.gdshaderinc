varying vec3 surface_position;
varying vec3 surface_normal;

vec3 surface_weights() {
	vec3 weights = pow(abs(normalize(surface_normal)), vec3(6.0));
	return weights / (weights.x + weights.y + weights.z);
}

vec3 surface_detail(sampler2D detail_map, float repeats) {
	vec3 weights = surface_weights();
	vec3 place = surface_position * repeats;
	vec3 side = texture(detail_map, place.zy).rgb;
	vec3 top = texture(detail_map, place.zx + vec2(0.37, 0.61)).rgb;
	vec3 front = texture(detail_map, place.xy + vec2(0.13, 0.29)).rgb;
	return side * weights.x + top * weights.y + front * weights.z;
}

vec3 surface_bumps(sampler2D normal_map, float repeats, float depth, mat3 local_to_view) {
	vec3 weights = surface_weights();
	vec3 place = surface_position * repeats;
	vec2 side = texture(normal_map, place.zy).rg * 2.0 - 1.0;
	vec2 top = texture(normal_map, place.zx + vec2(0.37, 0.61)).rg * 2.0 - 1.0;
	vec2 front = texture(normal_map, place.xy + vec2(0.13, 0.29)).rg * 2.0 - 1.0;
	vec3 bend = vec3(0.0, side.y, side.x) * weights.x;
	bend += vec3(top.y, 0.0, top.x) * weights.y;
	bend += vec3(front.x, front.y, 0.0) * weights.z;
	return normalize(local_to_view * (normalize(surface_normal) + bend * depth));
}
