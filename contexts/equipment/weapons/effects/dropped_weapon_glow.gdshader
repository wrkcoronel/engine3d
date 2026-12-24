shader_type spatial;
render_mode blend_add, depth_draw_never, shadows_disabled, fog_disabled, ambient_light_disabled, specular_disabled;

uniform vec3 glow_in_the_dark : source_color = vec3(0.62, 0.8, 1.0);
uniform vec3 glow_under_light : source_color = vec3(1.0, 0.56, 0.03);
uniform float body_strength = 0.036;
uniform float edge_strength = 0.25;
uniform float edge_sharpness = 2.0;
uniform float lit_strength = 0.42;
uniform float weakest_beam = 4.0;
uniform float whole_beam = 6.5;
uniform float pulse_seconds = 2.4;
uniform float weakest_pulse = 0.45;
uniform float whole_within = 3.4;
uniform float gone_beyond = 4.7;

varying float nearness;
varying flat float pulse;

void vertex() {
	vec3 place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float distance_to_player = distance(place, CAMERA_POSITION_WORLD);
	nearness = 1.0 - smoothstep(whole_within, gone_beyond, distance_to_player);
	float wave = 0.5 + 0.5 * sin(TIME * TAU / pulse_seconds);
	pulse = mix(weakest_pulse, 1.0, wave);
}

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float edge = pow(1.0 - facing, edge_sharpness);
	float strength = body_strength + edge_strength * edge;
	ALBEDO = glow_under_light;
	EMISSION = glow_in_the_dark * strength * pulse * nearness;
}

void light() {
	float strongest_channel = max(LIGHT_COLOR.r, max(LIGHT_COLOR.g, LIGHT_COLOR.b));
	float received = smoothstep(weakest_beam, whole_beam, strongest_channel * ATTENUATION);
	DIFFUSE_LIGHT += vec3(received * lit_strength * pulse * nearness);
}
