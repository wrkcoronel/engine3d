shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec2 blur_step = vec2(0.0);
uniform float exposure = 1.25;
uniform float shadow_crush = 0.012;
uniform float dark_saturation = 0.3;
uniform float bright_saturation = 0.62;
uniform float smear = 1.0;
uniform float grain = 0.05;

const int BLUR_TAPS = 22;

float grain_noise(vec2 pixel, float frame) {
	vec3 mixed = fract(vec3(pixel.xyx) * 0.1031 + frame * 0.013);
	mixed += dot(mixed, mixed.yzx + 33.33);
	return fract((mixed.x + mixed.y) * mixed.z);
}

vec3 moving_color(vec2 screen_uv, float jitter) {
	vec3 total = vec3(0.0);
	float pixels_per_tap = length(blur_step * vec2(textureSize(screen_texture, 0))) / float(BLUR_TAPS);
	float blur_level = clamp(log2(max(pixels_per_tap, 1.0)), 0.0, 1.5);
	for (int tap = 0; tap < BLUR_TAPS; tap++) {
		float along = (float(tap) + jitter) / float(BLUR_TAPS) - 0.5;
		total += textureLod(screen_texture, screen_uv + blur_step * along, blur_level).rgb;
	}
	return total / float(BLUR_TAPS);
}

float brightness_of(vec3 color) {
	return dot(color, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec3 sharp = moving_color(SCREEN_UV, grain_noise(FRAGCOORD.xy, floor(TIME * 60.0)));
	vec3 smeared = textureLod(screen_texture, SCREEN_UV, 1.6).rgb;
	float darkness = 1.0 - smoothstep(0.02, 0.35, brightness_of(smeared));
	vec3 color = mix(sharp, smeared, darkness * 0.55 * smear);
	color = max(color - vec3(shadow_crush), vec3(0.0)) * exposure;
	float brightness = brightness_of(color);
	float saturation = mix(dark_saturation, bright_saturation, smoothstep(0.12, 0.6, brightness));
	color = max(mix(vec3(brightness), color, saturation), vec3(0.0));
	float overexposed = smoothstep(0.75, 1.1, brightness);
	color = mix(color, vec3(1.0, 1.0, 0.94), overexposed * 0.8);
	float frame = floor(TIME * 24.0);
	float speck = grain_noise(floor(FRAGCOORD.xy * 0.5), frame) - 0.5;
	color += speck * grain * (0.12 + sqrt(brightness));
	COLOR = vec4(clamp(color, vec3(0.0), vec3(1.0)), 1.0);
}
