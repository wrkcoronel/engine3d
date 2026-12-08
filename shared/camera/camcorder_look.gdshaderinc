uniform float washed_out_amount : hint_range(0.0, 1.0) = 0.45;
uniform float grain_amount : hint_range(0.0, 0.5) = 0.11;
uniform float softness : hint_range(0.0, 1.0) = 0.55;
uniform float color_bleed_pixels = 2.5;
uniform float shadow_crush = 1.35;
uniform float highlight_gain = 2.6;
uniform vec3 shadow_tint : source_color = vec3(0.8, 0.83, 1.0);
uniform vec3 highlight_tint : source_color = vec3(1.0, 0.97, 0.88);

float camcorder_grain_noise(vec2 pixel, float frame) {
	vec3 mixed = fract(vec3(pixel.xyx) * 0.1031 + frame * 0.013);
	mixed += dot(mixed, mixed.yzx + 33.33);
	return fract((mixed.x + mixed.y) * mixed.z);
}

vec3 camcorder_soft_color(sampler2D screen, vec2 screen_uv, vec2 pixel_size) {
	vec3 sharp = textureLod(screen, screen_uv, 0.0).rgb;
	vec3 blurred = textureLod(screen, screen_uv, 1.5).rgb;
	vec3 soft = mix(sharp, blurred, softness);
	vec2 bleed = vec2(pixel_size.x * color_bleed_pixels, 0.0);
	float bled_red = textureLod(screen, screen_uv - bleed, 1.0).r;
	float bled_blue = textureLod(screen, screen_uv + bleed, 1.0).b;
	return vec3(mix(soft.r, bled_red, 0.5), soft.g, mix(soft.b, bled_blue, 0.5));
}

vec3 camcorder_tone(vec3 color) {
	vec3 crushed = pow(max(color, vec3(0.0)), vec3(shadow_crush)) * highlight_gain;
	vec3 clipped = vec3(1.0) - exp(-crushed * 1.4);
	float brightness = dot(clipped, vec3(0.299, 0.587, 0.114));
	vec3 tint = mix(shadow_tint, highlight_tint, smoothstep(0.02, 0.25, brightness));
	vec3 washed_out = mix(clipped, vec3(brightness), washed_out_amount);
	return washed_out * tint;
}

vec3 camcorder_add_grain(vec3 color, vec2 fragment_position, float time, float brightness) {
	float frame = floor(time * 24.0);
	float grain = camcorder_grain_noise(floor(fragment_position * 0.5), frame) - 0.5;
	return color + shadow_tint * grain * grain_amount * (0.35 + brightness);
}
