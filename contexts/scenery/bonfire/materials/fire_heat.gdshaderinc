uniform float fire_radius = 2.6;
uniform float fire_height = 2.2;

float heat_at(vec3 point, float own_heat) {
	float distance_from_center = length(point.xz);
	float inside_fire = 1.0 - smoothstep(0.5, fire_radius, distance_from_center);
	float below_flame_top = 1.0 - smoothstep(0.3, fire_height, point.y);
	return own_heat * inside_fire * below_flame_top;
}
