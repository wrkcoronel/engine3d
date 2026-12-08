shader_type spatial;

#include "res://contexts/scenery/house/materials/house_noise.gdshaderinc"

uniform vec3 ceiling_color : source_color = vec3(0.82, 0.8, 0.74);
uniform vec3 stain_color : source_color = vec3(0.5, 0.38, 0.2);
uniform vec3 smoke_color : source_color = vec3(0.62, 0.55, 0.4);
uniform float panel_width = 1.22;
uniform float stain_amount : hint_range(0.0, 1.0) = 0.8;

varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	vec2 point = local_position.xz;
	vec3 color = ceiling_color;
	float popcorn = house_hash(vec3(floor(point * 140.0), 3.0));
	color *= 0.9 + popcorn * 0.12;
	float distance_to_seam = abs(fract(point.x / panel_width) - 0.5) * panel_width;
	float seam = 1.0 - smoothstep(0.01, 0.02, distance_to_seam);
	color = mix(color, color * 0.6, seam);
	float smoke = house_layered_noise(vec3(point * 0.3, 9.0));
	color = mix(color, smoke_color, smoke * 0.45);
	float stain_noise = house_layered_noise(vec3(point * 0.9, 1.0));
	float stain_inside = smoothstep(0.6, 0.63, stain_noise);
	float stain_edge = smoothstep(0.58, 0.61, stain_noise) - smoothstep(0.61, 0.66, stain_noise);
	color = mix(color, stain_color, (stain_inside * 0.3 + stain_edge * 0.7) * stain_amount);
	ALBEDO = color;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
