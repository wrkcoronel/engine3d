#include "weapon_surface.gdshaderinc"

uniform vec4 cor : source_color = vec4(0.15, 0.16, 0.17, 1.0);
uniform float metalico = 0.6;
uniform float rugosidade = 0.4;
uniform sampler2D detalhe : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D relevo : filter_linear_mipmap_anisotropic, repeat_enable, hint_normal;
uniform float repeticoes = 7.0;
uniform float profundidade = 0.5;
uniform float desgaste = 0.75;
uniform vec4 cor_do_aco : source_color = vec4(0.47, 0.455, 0.43, 1.0);

float bare_steel(vec3 detail, float edge) {
	float worn_edge = smoothstep(0.25, 0.8, edge * (detail.g + 0.25));
	float worn_line = detail.b * 0.3;
	return clamp(max(worn_edge, worn_line) * desgaste, 0.0, 1.0);
}
