shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

#include "res://shared/camera/camcorder_look.gdshaderinc"

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float clear_distance = 4.0;
uniform float black_distance = 16.0;
uniform float scanline_amount : hint_range(0.0, 0.5) = 0.04;
uniform float vignette_start = 0.35;
uniform float vignette_end = 0.95;
uniform float vignette_amount : hint_range(0.0, 1.0) = 0.9;

float distance_from_eye(vec2 screen_uv, mat4 inverse_projection) {
	float depth = texture(depth_texture, screen_uv).r;
	vec3 device_position = vec3(screen_uv * 2.0 - 1.0, depth);
	vec4 view_position = inverse_projection * vec4(device_position, 1.0);
	return length(view_position.xyz / view_position.w);
}

float round_vignette(vec2 screen_uv, vec2 viewport_size) {
	float aspect = viewport_size.x / viewport_size.y;
	vec2 centered = (screen_uv - vec2(0.5)) * vec2(aspect, 1.0);
	return smoothstep(vignette_start, vignette_end, length(centered) * 1.1);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec3 scene_color = texture(screen_texture, SCREEN_UV).rgb;
	vec2 pixel_size = 1.0 / VIEWPORT_SIZE;
	vec3 camera_color = camcorder_soft_color(screen_texture, SCREEN_UV, pixel_size);
	float brightness = dot(camera_color, vec3(0.299, 0.587, 0.114));
	float eye_distance = distance_from_eye(SCREEN_UV, INV_PROJECTION_MATRIX);
	float darkness = smoothstep(clear_distance, black_distance, eye_distance);
	float shines_through = smoothstep(0.1, 0.5, brightness);
	darkness *= 1.0 - shines_through * 0.8;
	vec3 filtered = camcorder_tone(camera_color) * (1.0 - darkness);
	filtered = camcorder_add_grain(filtered, FRAGCOORD.xy, TIME, brightness);
	float scanline = 0.5 + 0.5 * sin(FRAGCOORD.y * PI);
	filtered *= 1.0 - scanline * scanline_amount;
	float vignette = round_vignette(SCREEN_UV, VIEWPORT_SIZE);
	filtered *= 1.0 - vignette * vignette_amount;
	ALBEDO = mix(scene_color, max(filtered, vec3(0.0)), strength);
}
