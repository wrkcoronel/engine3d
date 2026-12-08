shader_type spatial;

#include "res://contexts/scenery/bonfire/materials/fire_heat.gdshaderinc"

uniform vec3 bark_color : source_color = vec3(0.06, 0.047, 0.038);
uniform vec3 charred_color : source_color = vec3(0.014, 0.012, 0.011);

varying vec3 local_position;
varying float own_heat;

void vertex() {
	local_position = VERTEX;
	own_heat = COLOR.r;
}

void fragment() {
	float heat = heat_at(local_position, own_heat);
	float burnt = smoothstep(0.02, 0.3, heat);
	ALBEDO = mix(bark_color, charred_color, burnt);
	ROUGHNESS = 0.95;
}
