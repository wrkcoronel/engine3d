shader_type canvas_item;
render_mode unshaded;

#include "res://shared/camera/camcorder_look.gdshaderinc"

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float lens_bulge = 0.24;
uniform float aberration_strength = 0.03;
uniform float vignette_start = 0.42;
uniform float vignette_end = 1.0;
uniform float vignette_amount : hint_range(0.0, 1.0) = 0.92;
uniform float scanline_amount : hint_range(0.0, 0.5) = 0.05;

vec2 fisheye_uv(vec2 screen_uv, float aspect) {
	vec2 centered = (screen_uv - vec2(0.5)) * vec2(aspect, 1.0);
	float radius_squared = dot(centered, centered);
	float corner_squared = 0.25 * aspect * aspect + 0.25;
	float stretch = (1.0 + lens_bulge * radius_squared) / (1.0 + lens_bulge * corner_squared);
	return centered * stretch / vec2(aspect, 1.0) + vec2(0.5);
}

vec3 lens_color(vec2 lens_uv, vec2 pixel_size) {
	vec2 from_center = lens_uv - vec2(0.5);
	vec2 fringe = from_center * dot(from_center, from_center) * aberration_strength;
	float red = camcorder_soft_color(screen_texture, lens_uv + fringe, pixel_size).r;
	vec3 middle = camcorder_soft_color(screen_texture, lens_uv, pixel_size);
	float blue = camcorder_soft_color(screen_texture, lens_uv - fringe, pixel_size).b;
	return vec3(red, middle.g, blue);
}

float round_vignette(vec2 screen_uv, float aspect) {
	vec2 centered = (screen_uv - vec2(0.5)) * vec2(aspect, 1.0);
	return smoothstep(vignette_start, vignette_end, length(centered));
}

void fragment() {
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 lens_uv = fisheye_uv(SCREEN_UV, aspect);
	vec3 color = lens_color(lens_uv, SCREEN_PIXEL_SIZE);
	float brightness = dot(color, vec3(0.299, 0.587, 0.114));
	vec3 filtered = camcorder_tone(color);
	filtered = camcorder_add_grain(filtered, FRAGCOORD.xy, TIME, brightness);
	float scanline = 0.5 + 0.5 * sin(FRAGCOORD.y * PI);
	filtered *= 1.0 - scanline * scanline_amount;
	filtered *= 1.0 - round_vignette(SCREEN_UV, aspect) * vignette_amount;
	COLOR = vec4(max(filtered, vec3(0.0)), 1.0);
}
