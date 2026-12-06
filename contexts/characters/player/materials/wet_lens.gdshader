shader_type canvas_item;

uniform float wetness = 0.0;
uniform float droplet_time = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float droplet_layer(vec2 uv, float scale, float speed) {
	vec2 aspect = vec2(1.77, 1.0);
	vec2 grid_uv = uv * aspect * scale;
	grid_uv.y -= droplet_time * speed;
	vec2 cell = floor(grid_uv);
	vec2 local = fract(grid_uv) - 0.5;
	float rnd = hash21(cell);
	float x_offset = (rnd - 0.5) * 0.55;
	float y_offset = sin(droplet_time * 1.8 + rnd * 6.2831) * 0.22;
	vec2 delta = local - vec2(x_offset, y_offset);
	delta.y *= 0.72;
	float radius = mix(0.09, 0.20, fract(rnd * 17.3));
	float drop = 1.0 - smoothstep(radius * 0.55, radius, length(delta));
	float highlight = 1.0 - smoothstep(0.0, radius * 0.45, length(delta + vec2(0.03, 0.04)));
	return drop * (0.45 + highlight * 0.55);
}

void fragment() {
	if (wetness <= 0.001) {
		discard;
	}
	float drops_a = droplet_layer(UV, 7.0, 0.42);
	float drops_b = droplet_layer(UV + vec2(0.37, 0.19), 12.0, 0.68);
	float combined = clamp(drops_a + drops_b * 0.75, 0.0, 1.0);
	float alpha = combined * wetness * 0.42;
	COLOR = vec4(0.84, 0.95, 1.0, alpha);
}
