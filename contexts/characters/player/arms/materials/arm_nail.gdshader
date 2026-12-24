shader_type spatial;
render_mode cull_disabled;

#include "res://contexts/characters/player/arms/materials/arm_light.gdshaderinc"

uniform vec3 bed_color : source_color = vec3(0.68, 0.43, 0.36);
uniform vec3 moon_color : source_color = vec3(0.74, 0.58, 0.5);
uniform vec3 edge_color : source_color = vec3(0.62, 0.55, 0.42);
uniform vec3 dirt_color : source_color = vec3(0.12, 0.085, 0.055);

void fragment() {
	float across = abs(UV.x * 2.0 - 1.0);
	float toward_tip = 1.0 - UV.y;
	float moon = 1.0 - smoothstep(0.16, 0.26, toward_tip + across * across * 0.2);
	float free_edge = smoothstep(0.88, 0.91, toward_tip + across * across * 0.05);
	float under_edge = smoothstep(0.78, 0.86, toward_tip) * (1.0 - smoothstep(0.88, 0.97, toward_tip));
	float rim = max(smoothstep(0.72, 0.98, across), 1.0 - smoothstep(0.0, 0.1, toward_tip));
	vec3 color = mix(bed_color, moon_color, moon * 0.6);
	color = mix(color, edge_color, free_edge);
	color = mix(color, dirt_color, clamp(under_edge * 0.6 + rim * 0.5, 0.0, 0.7));
	ALBEDO = color;
	ROUGHNESS = mix(0.36, 0.8, rim);
	SPECULAR = 0.45;
}

void light() {
	vec3 incoming = softened_light(LIGHT_COLOR, ATTENUATION);
	float facing = dot(NORMAL, LIGHT);
	float lit = max(facing, 0.0);
	float wrapped = max((facing + 0.1) / 1.10, 0.0);
	vec3 bleeding = vec3(1.0, 0.6, 0.5) * max(wrapped - lit, 0.0);
	DIFFUSE_LIGHT += incoming * (vec3(lit) + bleeding) / PI;
	float shine = highlight(NORMAL, LIGHT, VIEW, ROUGHNESS);
	SPECULAR_LIGHT += incoming * shine * lit * SPECULAR_AMOUNT * SURFACE_REFLECTANCE;
}
