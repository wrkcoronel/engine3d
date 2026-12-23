shader_type spatial;

#include "weapon_surface.gdshaderinc"

uniform vec4 cor : source_color = vec4(0.27, 0.13, 0.055, 1.0);
uniform float rugosidade = 0.55;
uniform sampler2D detalhe : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D relevo : filter_linear_mipmap_anisotropic, repeat_enable, hint_normal;
uniform float repeticoes = 6.0;
uniform float profundidade = 0.6;
uniform float contraste = 1.0;

void vertex() {
	surface_position = VERTEX;
	surface_normal = NORMAL;
}

void fragment() {
	vec3 detail = surface_detail(detalhe, repeticoes);
	vec3 grain_color = pow(cor.rgb, vec3(1.0 + (0.6 - detail.r) * 1.4 * contraste));
	ALBEDO = grain_color * (1.0 - detail.b * 0.35 * contraste);
	ROUGHNESS = clamp(rugosidade + (detail.g - 0.55) * 0.5, 0.15, 1.0);
	NORMAL = surface_bumps(relevo, repeticoes, profundidade, mat3(VIEW_MATRIX * MODEL_MATRIX));
}
