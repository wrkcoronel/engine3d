shader_type spatial;

#include "res://contexts/scenery/house/materials/house_noise.gdshaderinc"

uniform vec3 first_color : source_color = vec3(0.7, 0.65, 0.55);
uniform vec3 second_color : source_color = vec3(0.62, 0.57, 0.47);
uniform vec3 dirt_color : source_color = vec3(0.25, 0.2, 0.14);
uniform float tile_size = 0.3;
uniform float tile_amount : hint_range(0.0, 1.0) = 1.0;
uniform float fiber_amount : hint_range(0.0, 1.0) = 0.0;
uniform float dirt_amount : hint_range(0.0, 1.0) = 0.5;
uniform float stain_amount : hint_range(0.0, 1.0) = 0.4;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.55;

varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

vec3 with_tiles(vec3 color, vec2 floor_point) {
	vec2 tile = floor(floor_point / tile_size);
	float checker = mod(tile.x + tile.y, 2.0);
	vec3 tiled = mix(color, second_color, checker);
	vec2 in_tile = fract(floor_point / tile_size);
	float edge_x = min(in_tile.x, 1.0 - in_tile.x);
	float edge_y = min(in_tile.y, 1.0 - in_tile.y);
	float grout = 1.0 - smoothstep(0.0, 0.02, min(edge_x, edge_y));
	tiled = mix(tiled, dirt_color, grout * 0.5);
	return mix(color, tiled, tile_amount);
}

vec3 with_fibers(vec3 color, vec2 floor_point) {
	float fibers = house_hash(vec3(floor(floor_point * 380.0), 0.0));
	float tufts = house_value_noise(vec3(floor_point * 45.0, 2.0));
	float shade = 0.7 + fibers * 0.2 + tufts * 0.2;
	return mix(color, color * shade, fiber_amount);
}

void fragment() {
	vec2 floor_point = local_position.xz;
	vec3 color = with_tiles(first_color, floor_point);
	color = with_fibers(color, floor_point);
	float dirt_noise = house_layered_noise(vec3(floor_point * 1.6, 0.0));
	float dirt = smoothstep(0.4, 0.85, dirt_noise) * dirt_amount;
	color = mix(color, dirt_color, dirt);
	float stain_noise = house_layered_noise(vec3(floor_point * 0.7, 5.0));
	float stain = smoothstep(0.66, 0.7, stain_noise) * stain_amount;
	color = mix(color, dirt_color * 0.6, stain);
	ALBEDO = color;
	ROUGHNESS = clamp(roughness_value + dirt * 0.3, 0.0, 1.0);
	SPECULAR = 0.4;
}
