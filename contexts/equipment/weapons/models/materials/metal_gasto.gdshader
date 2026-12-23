shader_type spatial;

#include "weapon_metal.gdshaderinc"

void vertex() {
	surface_position = VERTEX;
	surface_normal = NORMAL;
}

void fragment() {
	vec3 detail = surface_detail(detalhe, repeticoes);
	float steel = bare_steel(detail, 1.0 - COLOR.r);
	ALBEDO = mix(cor.rgb * (0.55 + detail.r * 0.9), cor_do_aco.rgb, steel);
	METALLIC = mix(metalico, 0.85, steel);
	ROUGHNESS = clamp(mix(rugosidade + (detail.g - 0.5) * 0.45, 0.34, steel), 0.12, 1.0);
	NORMAL = surface_bumps(relevo, repeticoes, profundidade, mat3(VIEW_MATRIX * MODEL_MATRIX));
}
