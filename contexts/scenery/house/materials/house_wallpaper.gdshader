shader_type spatial;

#include "res://contexts/scenery/house/materials/house_noise.gdshaderinc"

uniform vec3 wall_color : source_color = vec3(0.84, 0.82, 0.75);
uniform vec3 yellowed_color : source_color = vec3(0.66, 0.6, 0.44);
uniform vec3 grime_color : source_color = vec3(0.3, 0.26, 0.2);
uniform vec3 stain_color : source_color = vec3(0.55, 0.42, 0.24);
uniform vec3 band_light_color : source_color = vec3(0.52, 0.58, 0.64);
uniform vec3 band_dark_color : source_color = vec3(0.55, 0.45, 0.36);
uniform float band_enabled : hint_range(0.0, 1.0) = 1.0;
uniform float band_bottom = 1.72;
uniform float band_top = 1.86;
uniform float band_period = 0.15;
uniform float stripe_amount : hint_range(0.0, 1.0) = 0.0;
uniform float stripe_width = 0.09;
uniform float batten_spacing = 1.22;
uniform float floor_height = 0.66;
uniform float ceiling_height = 2.9;
uniform float stain_amount : hint_range(0.0, 1.0) = 0.6;

varying vec3 local_position;
varying vec3 local_normal;

void vertex() {
	local_position = VERTEX;
	local_normal = NORMAL;
}

vec3 with_band(vec3 color, float along, float height) {
	if (band_enabled < 0.5) {
		return color;
	}
	if (height < band_bottom || height > band_top) {
		return color;
	}
	float across = (height - band_bottom) / (band_top - band_bottom);
	if (across < 0.12 || across > 0.88) {
		return band_dark_color * 0.85;
	}
	float repeat = along / band_period;
	float cell = floor(repeat);
	vec2 inside = vec2(fract(repeat) - 0.5, (across - 0.5) * 1.3);
	float diamond = abs(inside.x) + abs(inside.y);
	vec3 diamond_color = band_light_color;
	if (mod(cell, 2.0) > 0.5) {
		diamond_color = band_dark_color;
	}
	if (diamond < 0.3) {
		return diamond_color;
	}
	if (diamond < 0.38) {
		return color * 0.8;
	}
	return color;
}

vec3 with_stripes(vec3 color, float along) {
	float stripe = step(0.5, fract(along / stripe_width));
	return mix(color, color * 0.86, stripe * stripe_amount);
}

vec3 with_battens(vec3 color, float along) {
	float distance_to_seam = abs(fract(along / batten_spacing) - 0.5) * batten_spacing;
	float seam = 1.0 - smoothstep(0.004, 0.012, distance_to_seam);
	return mix(color, color * 0.72, seam);
}

vec3 with_water_stains(vec3 color, float height) {
	float stain_noise = house_layered_noise(local_position * 1.4 + vec3(3.1, 0.0, 7.7));
	float near_ceiling = smoothstep(ceiling_height - 0.9, ceiling_height, height);
	float stain_inside = smoothstep(0.58, 0.62, stain_noise);
	float stain_edge = smoothstep(0.56, 0.6, stain_noise) - smoothstep(0.6, 0.64, stain_noise);
	float stain = (stain_inside * 0.35 + stain_edge * 0.6) * near_ceiling * stain_amount;
	return mix(color, stain_color, stain);
}

void fragment() {
	float along = house_along_wall(local_position, local_normal);
	float height = local_position.y;
	vec3 color = wall_color;
	float yellowing = house_layered_noise(local_position * vec3(0.6, 1.2, 0.6));
	color = mix(color, yellowed_color, smoothstep(0.35, 0.9, yellowing) * 0.55);
	color = with_stripes(color, along);
	color = with_band(color, along, height);
	color = with_battens(color, along);
	float scuff = house_layered_noise(local_position * 7.0);
	color = mix(color, grime_color, smoothstep(0.6, 0.85, scuff) * 0.35);
	float near_floor = 1.0 - smoothstep(floor_height, floor_height + 0.35, height);
	color = mix(color, grime_color, near_floor * 0.5);
	color = with_water_stains(color, height);
	ALBEDO = color;
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
}
