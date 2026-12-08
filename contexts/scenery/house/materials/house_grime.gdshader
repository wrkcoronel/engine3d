shader_type spatial;

#include "res://contexts/scenery/house/materials/house_noise.gdshaderinc"

uniform vec3 base_color : source_color = vec3(0.8);
uniform vec3 dirt_color : source_color = vec3(0.24, 0.2, 0.15);
uniform float dirt_amount : hint_range(0.0, 1.0) = 0.3;
uniform float dirt_scale = 5.0;
uniform float speckle_amount : hint_range(0.0, 1.0) = 0.0;
uniform float speckle_scale = 220.0;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.7;
uniform float metallic_value : hint_range(0.0, 1.0) = 0.0;
uniform float specular_value : hint_range(0.0, 1.0) = 0.5;

varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	float dirt_noise = house_layered_noise(local_position * dirt_scale);
	float dirt = smoothstep(0.42, 0.82, dirt_noise) * dirt_amount;
	float fine_noise = house_value_noise(local_position * dirt_scale * 9.0);
	vec3 color = base_color * (0.92 + fine_noise * 0.16);
	color = mix(color, dirt_color, dirt);
	float speckle = step(0.9, house_hash(floor(local_position * speckle_scale)));
	color = mix(color, color * 0.45, speckle * speckle_amount);
	ALBEDO = color;
	ROUGHNESS = clamp(roughness_value + dirt * 0.3, 0.0, 1.0);
	METALLIC = metallic_value * (1.0 - dirt * 0.7);
	SPECULAR = specular_value;
}
