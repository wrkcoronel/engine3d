shader_type spatial;

#include "weapon_metal.gdshaderinc"

// Metal das armas com uma janela aberta de verdade (janela de ejecao): os fragmentos dentro da caixa
// janela_min..janela_max (no espaco do proprio mesh) sao descartados, e por ela se ve o interior da arma
// (uma caixa escura com as faces para dentro), o ferrolho e o cartucho na camara.
// O receptor das armas e uma caixa fechada; sem isso nada de dentro apareceria.
uniform vec3 janela_min = vec3(0.0);
uniform vec3 janela_max = vec3(0.0);

void vertex() {
	surface_position = VERTEX;
	surface_normal = NORMAL;
}

void fragment() {
	bool above_start = all(greaterThan(surface_position, janela_min));
	bool below_end = all(lessThan(surface_position, janela_max));
	if (above_start && below_end) {
		discard;
	}
	vec3 detail = surface_detail(detalhe, repeticoes);
	float steel = bare_steel(detail, 1.0 - COLOR.r);
	ALBEDO = mix(cor.rgb * (0.55 + detail.r * 0.9), cor_do_aco.rgb, steel);
	METALLIC = mix(metalico, 0.85, steel);
	ROUGHNESS = clamp(mix(rugosidade + (detail.g - 0.5) * 0.45, 0.34, steel), 0.12, 1.0);
	NORMAL = surface_bumps(relevo, repeticoes, profundidade, mat3(VIEW_MATRIX * MODEL_MATRIX));
}
