shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float clear_distance = 5.0;
uniform float black_distance = 24.0;
uniform float washed_out_amount : hint_range(0.0, 1.0) = 0.55;
uniform float grain_amount : hint_range(0.0, 0.5) = 0.05;
uniform float vignette_amount : hint_range(0.0, 1.0) = 0.6;

float grain_noise(vec2 pixel, float frame) {
	vec3 mixed = fract(vec3(pixel.xyx) * 0.1031 + frame * 0.013);
	mixed += dot(mixed, mixed.yzx + 33.33);
	return fract((mixed.x + mixed.y) * mixed.z);
}

float distance_from_eye(vec2 screen_uv, mat4 inverse_projection) {
	float depth = texture(depth_texture, screen_uv).r;
	vec3 device_position = vec3(screen_uv * 2.0 - 1.0, depth);
	vec4 view_position = inverse_projection * vec4(device_position, 1.0);
	return length(view_position.xyz / view_position.w);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec3 scene_color = texture(screen_texture, SCREEN_UV).rgb;
	float eye_distance = distance_from_eye(SCREEN_UV, INV_PROJECTION_MATRIX);
	float darkness = smoothstep(clear_distance, black_distance, eye_distance);

	float brightness = dot(scene_color, vec3(0.299, 0.587, 0.114));
	float shines_through = smoothstep(0.12, 0.6, brightness);
	darkness *= 1.0 - shines_through * 0.85;
	vec3 washed_out = mix(scene_color, vec3(brightness), washed_out_amount);
	vec3 filtered = washed_out * (1.0 - darkness);

	float frame = floor(TIME * 24.0);
	float grain = grain_noise(floor(FRAGCOORD.xy), frame) - 0.5;
	filtered += vec3(grain * grain_amount * (0.3 + brightness));

	vec2 centered = SCREEN_UV - vec2(0.5);
	float vignette = smoothstep(0.25, 0.85, length(centered) * 1.2);
	filtered *= 1.0 - vignette * vignette_amount;

	ALBEDO = mix(scene_color, max(filtered, vec3(0.0)), strength);
}
