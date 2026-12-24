shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform vec3 glow_color : source_color = vec3(1.0, 0.0, 0.0);
uniform float near_energy = 0.9;
uniform float far_energy = 5.0;
uniform float far_distance = 20.0;
uniform float near_size = 0.13;
uniform float size_per_meter = 0.013;
uniform float distance_in_front = 0.09;

varying float energy;

void vertex() {
	vec3 center = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz;
	float size = max(near_size, length(center) * size_per_meter);
	energy = mix(near_energy, far_energy, smoothstep(5.0, far_distance, length(center)));
	center -= normalize(center) * distance_in_front;
	MODELVIEW_MATRIX = mat4(1.0);
	VERTEX = center + vec3(VERTEX.xy * size, 0.0);
}

void fragment() {
	float reach = 1.0 - clamp(length(UV - vec2(0.5)) * 2.0, 0.0, 1.0);
	float core = pow(reach, 5.0);
	float halo = reach * reach * 0.12;
	ALBEDO = glow_color * (core + halo) * energy;
}
