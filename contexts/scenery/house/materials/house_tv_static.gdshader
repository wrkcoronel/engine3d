shader_type spatial;
render_mode unshaded;

#include "res://contexts/scenery/house/materials/house_noise.gdshaderinc"

uniform float brightness = 0.85;
uniform float roll_speed = 0.35;
uniform vec3 tint : source_color = vec3(0.82, 0.9, 1.0);

varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	float frame = floor(TIME * 30.0);
	vec2 cell = floor(local_position.xy * 260.0);
	float snow = house_hash(vec3(cell, frame));
	float scanline = 0.75 + 0.25 * sin(local_position.y * 1400.0);
	float roll_position = fract(local_position.y * 1.6 - TIME * roll_speed);
	float roll = 0.8 + 0.2 * smoothstep(0.0, 0.1, roll_position);
	float level = snow * scanline * roll * brightness;
	ALBEDO = vec3(level) * tint;
}
