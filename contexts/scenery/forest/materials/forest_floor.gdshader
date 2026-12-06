shader_type spatial;
render_mode cull_back;

uniform vec3 soil_color : source_color = vec3(0.07, 0.05, 0.035);
uniform vec3 dry_leaf_color : source_color = vec3(0.46, 0.36, 0.26);
uniform vec3 dark_leaf_color : source_color = vec3(0.2, 0.13, 0.08);
uniform vec3 pale_leaf_color : source_color = vec3(0.58, 0.52, 0.44);
uniform float leaves_per_meter = 3.5;
uniform vec2 half_size = vec2(35.0, 35.0);
uniform float ragged_edge_width = 10.0;
uniform vec3 field_soil_color : source_color = vec3(0.05, 0.04, 0.03);

varying vec3 local_position;

vec2 random_offset(vec2 cell) {
	vec2 mixed = vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)));
	return fract(sin(mixed) * 43758.5453);
}

float random_value(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 nearest_leaf(vec2 point) {
	vec2 cell = floor(point);
	vec2 inside = fract(point);
	float closest = 8.0;
	vec2 closest_cell = cell;
	for (int row = -1; row <= 1; row++) {
		for (int column = -1; column <= 1; column++) {
			vec2 neighbor = vec2(float(column), float(row));
			vec2 leaf_center = neighbor + random_offset(cell + neighbor);
			float distance_to_leaf = length(leaf_center - inside);
			if (distance_to_leaf < closest) {
				closest = distance_to_leaf;
				closest_cell = cell + neighbor;
			}
		}
	}
	return vec3(closest, closest_cell);
}

vec3 leaf_color(vec2 leaf_cell) {
	float pick = random_value(leaf_cell);
	vec3 color = mix(dark_leaf_color, dry_leaf_color, smoothstep(0.1, 0.6, pick));
	return mix(color, pale_leaf_color, smoothstep(0.85, 1.0, pick));
}

float edge_amount(vec2 point) {
	vec2 distance_to_edge = half_size - abs(point);
	float nearest_edge = min(distance_to_edge.x, distance_to_edge.y);
	float wobble = random_value(floor(point * 1.5)) * 0.5;
	return clamp(nearest_edge / ragged_edge_width - wobble, 0.0, 1.0);
}

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	vec2 point = local_position.xz;
	vec3 big_leaves = nearest_leaf(point * leaves_per_meter);
	vec3 small_leaves = nearest_leaf(point * leaves_per_meter * 2.3 + vec2(17.0, 5.0));
	vec3 top_color = leaf_color(big_leaves.yz);
	vec3 under_color = leaf_color(small_leaves.yz) * 0.7;
	float leaf_edge = smoothstep(0.32, 0.5, big_leaves.x);
	vec3 litter = mix(top_color, under_color, leaf_edge);
	float gap = smoothstep(0.45, 0.6, small_leaves.x) * leaf_edge;
	vec3 forest_color = mix(litter, soil_color, gap);
	ALBEDO = mix(field_soil_color, forest_color, edge_amount(point));
	ROUGHNESS = 0.95;
}
