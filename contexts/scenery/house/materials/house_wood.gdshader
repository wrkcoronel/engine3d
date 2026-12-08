shader_type spatial;

#include "res://contexts/scenery/house/materials/house_noise.gdshaderinc"

uniform vec3 light_color : source_color = vec3(0.42, 0.27, 0.16);
uniform vec3 dark_color : source_color = vec3(0.22, 0.13, 0.07);
uniform vec3 dirt_color : source_color = vec3(0.12, 0.09, 0.06);
uniform float grain_frequency = 22.0;
uniform float grain_contrast : hint_range(0.0, 1.0) = 0.55;
uniform float board_width = 0.16;
uniform float dirt_amount : hint_range(0.0, 1.0) = 0.25;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.6;

varying vec3 local_position;
varying vec3 local_normal;

void vertex() {
	local_position = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	float across = local_position.x;
	float along = local_position.y;
	float depth = local_position.z;
	if (abs(local_normal.x) > 0.5) {
		across = local_position.z;
		depth = local_position.x;
	}
	if (abs(local_normal.y) > 0.5) {
		across = local_position.z;
		along = local_position.x;
		depth = local_position.y;
	}
	float board = floor(across / board_width);
	float board_seed = house_hash(vec3(board, 3.7, 11.3)) * 37.0;
	float board_tone = house_hash(vec3(board, 8.1, 2.9));
	float sway = house_layered_noise(vec3(across * 2.2, along * 0.7, board_seed)) - 0.5;
	float wiggle = house_value_noise(vec3(across * 9.0, along * 2.6, board_seed + depth)) - 0.5;
	float ring_position = across * grain_frequency + sway * 4.0 + wiggle * 0.7 + board_seed;
	float ring = fract(ring_position);
	float latewood = smoothstep(0.55, 0.85, ring) * (1.0 - smoothstep(0.85, 1.0, ring));
	float blur = clamp(fwidth(ring_position) * 1.5, 0.0, 1.0);
	latewood = mix(latewood, 0.22, blur);
	float figure = house_layered_noise(vec3(across * 3.0, along * 0.45, board_seed));
	float shade = board_tone * 0.3 + smoothstep(0.35, 0.85, figure) * 0.25;
	vec3 base = mix(light_color, dark_color, shade);
	vec3 color = mix(base, dark_color, latewood * grain_contrast);
	float fiber = house_value_noise(vec3(across * 220.0, along * 5.0, board_seed));
	color *= 0.93 + fiber * 0.1;
	float dirt_noise = house_layered_noise(local_position * 4.0);
	float dirt = smoothstep(0.5, 0.9, dirt_noise) * dirt_amount;
	color = mix(color, dirt_color, dirt);
	ALBEDO = color;
	ROUGHNESS = clamp(roughness_value + dirt * 0.25 + latewood * 0.08, 0.0, 1.0);
	SPECULAR = 0.4;
}
