shader_type spatial;
render_mode cull_disabled, depth_draw_always;

uniform vec4 shallow_color : source_color = vec4(0.14, 0.72, 0.78, 1.0);
uniform vec4 deep_color : source_color = vec4(0.03, 0.24, 0.38, 1.0);
uniform vec4 foam_color : source_color = vec4(0.86, 0.96, 0.99, 1.0);
uniform float wave_height = 0.012;
uniform float wave_speed = 1.4;
uniform float ripple_scale = 2.6;
uniform float refraction_strength = 0.022;
uniform float depth_fade_distance = 1.25;
uniform float edge_foam_distance = 0.12;
uniform float caustics_strength = 0.24;

uniform float shader_time = 0.0;
uniform vec4 ripples[16];

uniform sampler2D depth_texture : hint_depth_texture, filter_linear_mipmap;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

varying vec3 world_pos;

float wave_elevation(vec2 xz, float t) {
	float primary = sin(xz.x * 2.1 + t * 1.3 + xz.y * 0.8);
	float secondary = cos(xz.y * 2.5 - t * 1.05 + xz.x * 0.9);
	return (primary * 0.55 + secondary * 0.45) * wave_height;
}

vec3 impact_ripples(vec2 xz) {
	float total_height = 0.0;
	vec2 total_grad = vec2(0.0);
	for (int i = 0; i < 16; i++) {
		vec4 r = ripples[i];
		if (r.w <= 0.001) {
			continue;
		}
		float age = shader_time - r.z;
		if (age < 0.0 || age > 2.4) {
			continue;
		}
		vec2 delta = xz - r.xy;
		float dist = length(delta);
		float radius = age * 2.6;
		float band = exp(-pow(dist - radius, 2.0) * 6.5);
		float decay = exp(-age * 1.45) * r.w;
		float phase = (dist - radius) * 18.0;
		float wave = sin(phase) * band * decay;
		total_height += wave * 0.035;
		if (dist > 0.001) {
			vec2 dir = delta / dist;
			float slope = cos(phase) * 18.0 * band * decay * 0.035;
			total_grad += dir * slope;
		}
	}
	return vec3(total_grad.x, total_grad.y, total_height);
}

vec2 ripple_gradient(vec2 xz, float t) {
	vec2 p = xz * ripple_scale;
	float w1 = p.x * 1.7 + p.y * 1.1 + t * 1.4;
	float w2 = p.x * 2.3 - p.y * 1.9 - t * 1.1;
	float w3 = p.x * 3.7 + p.y * 3.1 - t * 1.8;
	float gx = cos(w1) * 1.7 + cos(w2) * 2.3 * 0.7 + cos(w3) * 3.7 * 0.35;
	float gz = cos(w1) * 1.1 - cos(w2) * 1.9 * 0.7 + cos(w3) * 3.1 * 0.35;
	return vec2(gx, gz) * 0.028;
}

float caustic_pattern(vec2 xz, float t) {
	vec2 p = xz * 2.8;
	float a = sin(p.x + t * 1.1 + sin(p.y * 1.3 - t * 0.9));
	float b = cos(p.y * 1.2 - t * 0.85 + cos(p.x * 1.4 + t * 1.0));
	float ridge = 1.0 - abs(a + b) * 0.5;
	return pow(clamp(ridge, 0.0, 1.0), 4.0);
}

void vertex() {
	vec3 world_vertex = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	vec3 impact = impact_ripples(world_vertex.xz);
	VERTEX.y += wave_elevation(world_vertex.xz, t) + impact.z;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * wave_speed;
	vec3 impact = impact_ripples(world_pos.xz);
	vec2 grad = ripple_gradient(world_pos.xz, t) + impact.xy * 1.8;
	vec3 local_normal = normalize(vec3(-grad.x, 1.0, -grad.y));
	if (!FRONT_FACING) {
		local_normal = -local_normal;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(local_normal, 0.0)).xyz);

	float raw_depth = texture(depth_texture, SCREEN_UV).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, raw_depth);
	vec4 view_behind = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	view_behind.xyz /= view_behind.w;
	float water_depth = max(VERTEX.z - view_behind.z, 0.0);

	float depth_factor = 1.0 - exp(-water_depth / depth_fade_distance);
	vec2 refracted_uv = clamp(
		SCREEN_UV + grad * refraction_strength * clamp(water_depth, 0.15, 1.0),
		vec2(0.002),
		vec2(0.998)
	);
	vec3 underwater_screen = texture(screen_texture, refracted_uv).rgb;
	float caustics = caustic_pattern(world_pos.xz, t) * caustics_strength * (1.0 - depth_factor * 0.45);
	underwater_screen += shallow_color.rgb * caustics;

	vec3 water_tint = mix(shallow_color.rgb, deep_color.rgb, depth_factor);
	vec3 body_color = mix(underwater_screen, water_tint, clamp(0.28 + depth_factor * 0.56, 0.0, 0.86));

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 sky_reflection = vec3(0.42, 0.60, 0.70);
	vec3 final_color = mix(body_color, sky_reflection, fresnel * 0.55);

	float impact_foam = clamp(length(impact.xy) * 2.2, 0.0, 0.65);
	float edge_foam = 1.0 - smoothstep(0.0, edge_foam_distance, water_depth);
	final_color = mix(final_color, foam_color.rgb, max(edge_foam * 0.35, impact_foam));

	ALBEDO = final_color;
	ROUGHNESS = 0.05;
	METALLIC = 0.04;
	SPECULAR = 0.8;
}
