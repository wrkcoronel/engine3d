shader_type spatial;
render_mode cull_disabled;

uniform vec3 hair_color : source_color = vec3(0.12, 0.09, 0.065);
uniform vec3 moss_color : source_color = vec3(0.13, 0.13, 0.065);
uniform float hairs_per_tuft = 2.0;
uniform float sway = 0.012;

float hash(float seed) {
	return fract(sin(seed * 127.1) * 43758.5453);
}

void vertex() {
	float tip = 1.0 - UV.y;
	tip = tip * tip;
	VERTEX.x += sin(TIME * 1.7 + UV.x * 3.0) * sway * tip;
	VERTEX.z += cos(TIME * 1.3 + UV.x * 5.0) * sway * tip;
}

void fragment() {
	float along = 1.0 - UV.y;
	float across = UV.x * hairs_per_tuft + sin(along * 5.0 + UV.x) * 0.35;
	float hair = floor(across);
	float hair_length = mix(0.45, 1.0, hash(hair));
	float half_width = mix(0.5, 0.16, along / hair_length);
	float from_center = abs(fract(across) - 0.5);
	if (along > hair_length || from_center > half_width) {
		discard;
	}
	vec3 color = mix(hair_color, moss_color, COLOR.g * smoothstep(0.1, 0.7, along));
	ALBEDO = color * COLOR.r * mix(0.45, 1.25, along) * mix(0.7, 1.3, hash(hair + 9.0));
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	BACKLIGHT = color * 0.25;
}
