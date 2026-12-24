shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec3 glow_color : source_color = vec3(1.0, 0.7, 0.18);
uniform float energy = 2.0;
uniform float opacity : hint_range(0.0, 1.0) = 0.5;
instance uniform float brightness = 1.0;

void fragment() {
	ALBEDO = glow_color * energy * brightness;
	ALPHA = mix(0.12, opacity, brightness);
}
