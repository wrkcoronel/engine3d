shader_type spatial;

#include "res://contexts/scenery/house/materials/house_noise.gdshaderinc"

uniform vec3 siding_color : source_color = vec3(0.74, 0.71, 0.62);
uniform vec3 stripe_color : source_color = vec3(0.33, 0.22, 0.14);
uniform vec3 rust_color : source_color = vec3(0.36, 0.2, 0.09);
uniform vec3 dirt_color : source_color = vec3(0.2, 0.18, 0.14);
uniform float stripe_bottom = 2.0;
uniform float stripe_top = 2.18;
uniform float rib_spacing = 0.2;
uniform float rust_amount : hint_range(0.0, 1.0) = 0.6;
uniform float splash_height = 1.4;
uniform float metallic_value : hint_range(0.0, 1.0) = 0.35;

varying vec3 local_position;
varying vec3 local_normal;

void vertex() {
	local_position = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	float along = house_along_wall(local_position, local_normal);
	float height = local_position.y;
	vec3 color = siding_color;
	if (height > stripe_bottom && height < stripe_top) {
		color = stripe_color;
	}
	float streaks = house_layered_noise(vec3(along * 7.0, height * 0.5, 2.0));
	float rust = smoothstep(0.6, 0.8, streaks) * rust_amount;
	color = mix(color, rust_color, rust);
	float blotches = house_layered_noise(local_position * 2.5);
	color = mix(color, dirt_color, smoothstep(0.55, 0.85, blotches) * 0.4);
	float splash = 1.0 - smoothstep(0.3, splash_height, height);
	color = mix(color, dirt_color, splash * 0.6);
	float rib = sin(along * TAU / rib_spacing);
	NORMAL_MAP = vec3(0.5 + rib * 0.16, 0.5, 1.0);
	ALBEDO = color;
	ROUGHNESS = clamp(0.55 + rust * 0.4 + splash * 0.2, 0.0, 1.0);
	METALLIC = metallic_value * (1.0 - rust);
}
