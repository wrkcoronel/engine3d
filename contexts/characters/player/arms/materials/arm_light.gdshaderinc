const float SURFACE_REFLECTANCE = 0.045;
uniform float brightest_light = 8.0;

vec3 softened_light(vec3 light_color, float attenuation) {
	vec3 incoming = light_color * attenuation;
	float strength = max(max(incoming.r, incoming.g), incoming.b);
	return incoming / (1.0 + strength / brightest_light);
}

float highlight(vec3 normal, vec3 toward_light, vec3 toward_eye, float roughness) {
	vec3 halfway = normalize(toward_light + toward_eye);
	float facing = max(dot(normal, halfway), 0.0);
	float squared = roughness * roughness * roughness * roughness;
	float spread = facing * facing * (squared - 1.0) + 1.0;
	return squared / (4.0 * PI * spread * spread);
}
