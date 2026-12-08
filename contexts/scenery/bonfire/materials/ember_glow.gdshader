shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://contexts/scenery/bonfire/materials/fire_noise.gdshaderinc"
#include "res://contexts/scenery/bonfire/materials/fire_heat.gdshaderinc"

uniform vec3 ember_color : source_color = vec3(1.0, 0.3, 0.05);
uniform vec3 hot_ember_color : source_color = vec3(1.0, 0.58, 0.2);
uniform float ember_energy = 1.8;
uniform float base_glow = 0.0;
uniform float patch_energy = 0.9;
uniform float patch_scale = 5.0;
uniform float crack_scale = 16.0;
uniform float crack_width = 0.12;
uniform float crack_energy = 0.25;
uniform float rim_energy = 1.1;

varying vec3 local_position;
varying float own_heat;

void vertex() {
	local_position = VERTEX;
	own_heat = COLOR.r;
}

float smoldering_patch(vec3 point) {
	float patch_noise = value_noise_3d(point * patch_scale);
	return smoothstep(0.56, 0.82, patch_noise);
}

float crack_glow(vec3 point) {
	float edge = cell_pattern_3d(point * crack_scale).x;
	float pixel_size = max(fwidth(edge), 0.0001);
	float crack = 1.0 - smoothstep(crack_width - pixel_size, crack_width + pixel_size, edge);
	float far_away = clamp(pixel_size * 3.0, 0.0, 1.0);
	return mix(crack, crack_width * 1.5, far_away);
}

float rim_glow(vec3 normal, vec3 view) {
	float facing = clamp(dot(normal, view), 0.0, 1.0);
	return pow(1.0 - facing, 3.0);
}

void fragment() {
	float heat = heat_at(local_position, own_heat);
	float flicker_phase = value_noise_3d(local_position * 2.5) * 9.0;
	float flicker = 0.75 + 0.25 * sin(TIME * 2.3 + flicker_phase);
	float patches = smoldering_patch(local_position);
	float cracks = crack_glow(local_position) * crack_energy;
	float rim = rim_glow(NORMAL, VIEW) * rim_energy;
	float surface_glow = base_glow + patches * patch_energy + cracks + rim;
	float glowing_heat = smoothstep(0.15, 0.95, heat);
	vec3 glow_color = mix(ember_color, hot_ember_color, heat * patches);
	ALBEDO = glow_color * ember_energy * surface_glow * glowing_heat * flicker;
}
