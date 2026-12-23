shader_type canvas_item;

uniform float strength = 0.5;

void fragment() {
	vec2 from_center = UV - vec2(0.5);
	float corner_distance = length(from_center * vec2(1.0, 0.9)) * 1.42;
	float darkness = smoothstep(0.45, 1.05, corner_distance) * strength;
	COLOR = vec4(0.0, 0.01, 0.0, darkness);
}
