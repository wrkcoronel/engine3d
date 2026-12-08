shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://contexts/scenery/bonfire/materials/fire_noise.gdshaderinc"

uniform vec3 core_color : source_color = vec3(1.0, 0.9, 0.66);
uniform vec3 body_color : source_color = vec3(1.0, 0.56, 0.16);
uniform vec3 edge_color : source_color = vec3(0.8, 0.16, 0.03);
uniform float brightness = 2.0;
uniform float rise_speed = 1.4;
uniform float tip_width = 0.35;
uniform float sway_amount = 0.12;
uniform float tear_strength = 1.0;
uniform float edge_wobble = 0.55;
uniform float heat_gain = 2.2;
instance uniform float flame_seed = 0.0;
instance uniform float flame_spread = 0.7;

void vertex() {
	vec3 camera_right = INV_VIEW_MATRIX[0].xyz;
	vec3 side_axis = normalize(vec3(camera_right.x, 0.0, camera_right.z));
	vec3 up_axis = vec3(0.0, 1.0, 0.0);
	vec3 facing_axis = cross(side_axis, up_axis);
	vec3 model_scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	mat4 facing_camera = mat4(
		vec4(side_axis * model_scale.x, 0.0),
		vec4(up_axis * model_scale.y, 0.0),
		vec4(facing_axis * model_scale.z, 0.0),
		MODEL_MATRIX[3]
	);
	MODELVIEW_MATRIX = VIEW_MATRIX * facing_camera;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

float sway_offset(float height, float time_now) {
	float slow_wave = value_noise_2d(vec2(time_now * 0.4, flame_seed * 3.1)) - 0.5;
	float travelling_wave = value_noise_2d(vec2(time_now * 1.3 - height * 2.0, flame_seed * 5.7)) - 0.5;
	float wave = slow_wave * 1.4 + travelling_wave * 0.6;
	return wave * sway_amount * height;
}

float turbulence_at(vec2 flame_point, float time_now) {
	vec2 rising_point = vec2(flame_point.x * 2.4 + flame_seed, flame_point.y * 2.6 - time_now);
	vec2 warp_point = rising_point * 0.7 + vec2(flame_seed * 1.3, 0.0);
	float warp = gradient_noise_2d(warp_point) - 0.5;
	vec2 large_point = rising_point + vec2(warp * 1.2, 0.0);
	vec2 small_point = vec2(flame_point.x * 5.2 - flame_seed, flame_point.y * 5.8 - time_now * 1.7);
	float large_licks = layered_noise_2d(large_point);
	float small_licks = layered_noise_2d(small_point);
	return large_licks * 0.65 + small_licks * 0.35;
}

float column_mask(float across, float height) {
	float width = mix(flame_spread, tip_width, pow(height, 0.9));
	float distance_from_axis = abs(across);
	return 1.0 - smoothstep(width * 0.3, width, distance_from_axis);
}

float border_fade(float across, float height) {
	float side_fade = 1.0 - smoothstep(0.65, 1.0, abs(across));
	float top_fade = 1.0 - smoothstep(0.7, 1.0, height);
	float bottom_fade = smoothstep(0.0, 0.14, height);
	return side_fade * top_fade * bottom_fade;
}

vec3 flame_color(float flame) {
	float body_amount = smoothstep(0.05, 0.5, flame);
	float core_amount = smoothstep(0.55, 0.95, flame);
	vec3 outer_color = mix(edge_color, body_color, body_amount);
	return mix(outer_color, core_color, core_amount);
}

void fragment() {
	float height = clamp(1.0 - UV.y, 0.0, 1.0);
	float across = UV.x * 2.0 - 1.0;
	float time_now = TIME * rise_speed;
	float swayed_across = across + sway_offset(height, time_now);
	float turbulence = turbulence_at(vec2(swayed_across, height), time_now);
	float wobble = (turbulence - 0.5) * edge_wobble * (0.3 + height);
	float column = column_mask(swayed_across + wobble, height);
	float cooling = 1.0 - pow(height, 1.5) * 0.9;
	float heat = column * border_fade(across, height) * cooling;
	float tear = turbulence * tear_strength * (0.3 + height * 0.7);
	float flame = clamp((heat - tear) * heat_gain, 0.0, 1.0);
	ALBEDO = flame_color(flame) * brightness;
	ALPHA = smoothstep(0.0, 0.2, flame);
}
