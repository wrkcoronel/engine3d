shader_type spatial;

#include "res://contexts/scenery/bonfire/materials/fire_noise.gdshaderinc"

uniform vec3 coal_color : source_color = vec3(0.025, 0.02, 0.018);
uniform vec3 ash_color : source_color = vec3(0.07, 0.062, 0.058);
uniform float ash_scale = 7.0;
uniform float bed_radius = 1.0;

varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	float distance_from_center = length(local_position.xz) / bed_radius;
	float outer_ring = smoothstep(0.5, 1.0, distance_from_center);
	float ash_spots = smoothstep(0.35, 0.65, value_noise_3d(local_position * ash_scale));
	ALBEDO = mix(coal_color, ash_color, outer_ring * ash_spots);
	ROUGHNESS = 1.0;
}
