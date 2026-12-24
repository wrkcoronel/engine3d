shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D leaf_color : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D leaf_normal : hint_normal, filter_linear_mipmap, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform float sway_size = 0.03;
uniform float cutoff = 0.42;
uniform float glow_through = 0.42;
uniform float mip_boost = 0.13;
uniform float leaf_roughness = 0.55;
uniform float leaf_gloss = 0.2;
uniform float warmth = 1.0;
uniform float gone_within = 0.4;
uniform float whole_beyond = 0.75;

varying float crown_shade;
varying float plant_variation;
varying float distance_to_player;

float hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	crown_shade = COLOR.r;
	vec3 plant_origin = MODEL_MATRIX[3].xyz;
	plant_variation = fract(hash(floor(plant_origin.xz * 3.0)) + COLOR.g);
	vec3 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float phase = world_position.x * 0.35 + world_position.z * 0.5 + COLOR.g * 5.0;
	float breeze = sin(TIME * 1.1 + phase) + 0.45 * sin(TIME * 2.7 + phase * 2.3);
	float freedom = smoothstep(0.0, 1.0, VERTEX.y);
	VERTEX.x += breeze * sway_size * freedom;
	VERTEX.z += breeze * sway_size * 0.6 * freedom;
	vec3 swayed_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	distance_to_player = distance(swayed_position, MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
}

float alpha_with_mip_boost(float alpha, vec2 texel_position) {
	vec2 step_x = dFdx(texel_position);
	vec2 step_y = dFdy(texel_position);
	float mip = max(0.0, 0.5 * log2(max(dot(step_x, step_x), dot(step_y, step_y))));
	return alpha * (1.0 + mip * mip_boost);
}

float scattered_threshold(vec2 pixel) {
	return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
}

void fragment() {
	float presence = smoothstep(gone_within, whole_beyond, distance_to_player);
	if (presence < 1.0 && presence <= scattered_threshold(FRAGCOORD.xy)) {
		discard;
	}
	vec4 leaf = texture(leaf_color, UV);
	vec2 texel_position = UV * vec2(textureSize(leaf_color, 0));
	float alpha = alpha_with_mip_boost(leaf.a, texel_position);
	if (alpha < cutoff) {
		discard;
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float brightness = mix(0.72, 1.22, plant_variation);
	vec3 warm_shift = mix(vec3(0.94, 1.02, 0.95), vec3(1.14, 1.0, 0.82), fract(plant_variation * 7.0));
	warm_shift = mix(vec3(1.0), warm_shift, warmth);
	vec3 color = leaf.rgb * tint * warm_shift * brightness;
	ALBEDO = color * mix(0.55, 1.0, crown_shade);
	NORMAL_MAP = texture(leaf_normal, UV).rgb;
	NORMAL_MAP_DEPTH = 0.7;
	ROUGHNESS = leaf_roughness;
	SPECULAR = leaf_gloss * crown_shade;
	AO = crown_shade;
	AO_LIGHT_AFFECT = 0.25;
	BACKLIGHT = color * mix(vec3(0.9, 1.0, 0.8), vec3(1.25, 1.2, 0.45), warmth) * glow_through * 2.0;
}
