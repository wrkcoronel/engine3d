class_name PlantMaterials
extends RefCounted

const LEAF_SHADER_PATH := "res://contexts/scenery/sunlit_forest/materials/leaf.gdshader"
const TEXTURE_FOLDER := "res://contexts/scenery/sunlit_forest/textures/"
const LEAF_TINTS := {
	"pine_twig": Color(1.25, 1.45, 0.72),
	"broadleaf_leaf": Color(0.95, 1.1, 0.62),
	"young_leaf": Color(1.35, 1.25, 0.72),
	"bush": Color(0.85, 1.02, 0.5),
	"leafy": Color(0.72, 0.9, 0.5),
	"nettle": Color(1.1, 1.3, 0.72),
	"fern": Color(1.35, 1.2, 0.62),
	"grass": Color(1.45, 1.6, 0.75),
	"blade": Color(0.95, 1.1, 0.6),
}
const LEAF_SWAY := {
	"pine_twig": 0.035,
	"broadleaf_leaf": 0.06,
	"young_leaf": 0.035,
	"grass": 0.05,
	"blade": 0.04,
}
const SOLID_TINTS := {
	"broadleaf_trunk": Color(0.95, 0.95, 0.85),
	"young_trunk": Color(0.62, 0.6, 0.52),
	"young_branch": Color(0.62, 0.6, 0.52),
}
const SHARED_TEXTURES := {"pine_dead": "pine_bark"}
const DEFAULT_SWAY := 0.02
const NIGHT_TINT := Color(0.82, 0.92, 0.8)
const NIGHT_TINT_SHARE := 0.75
const NIGHT_ROUGHNESS := 0.36
const NIGHT_GLOSS := 0.55
const NIGHT_GLOW_THROUGH := 0.16

var is_night := false

var _built := {}


func material_named(material_name: String) -> Material:
	if not _built.has(material_name):
		_built[material_name] = _build(material_name)
	return _built[material_name] as Material


func _build(material_name: String) -> Material:
	if LEAF_TINTS.has(material_name):
		return _build_leaf(material_name)
	return _build_solid(material_name)


func _build_leaf(material_name: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(LEAF_SHADER_PATH) as Shader
	var color_path := "%s%s_color.png" % [TEXTURE_FOLDER, material_name]
	var normal_path := "%s%s_normal.jpg" % [TEXTURE_FOLDER, material_name]
	material.set_shader_parameter("leaf_color", load(color_path))
	material.set_shader_parameter("leaf_normal", load(normal_path))
	var tint := LEAF_TINTS[material_name] as Color
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("sway_size", LEAF_SWAY.get(material_name, DEFAULT_SWAY))
	if is_night:
		_apply_night_look(material, tint)
	return material


func _apply_night_look(material: ShaderMaterial, tint: Color) -> void:
	material.set_shader_parameter("tint", tint.lerp(NIGHT_TINT, NIGHT_TINT_SHARE))
	material.set_shader_parameter("warmth", 0.0)
	material.set_shader_parameter("leaf_roughness", NIGHT_ROUGHNESS)
	material.set_shader_parameter("leaf_gloss", NIGHT_GLOSS)
	material.set_shader_parameter("glow_through", NIGHT_GLOW_THROUGH)


func _build_solid(material_name: String) -> StandardMaterial3D:
	var texture_name := SHARED_TEXTURES.get(material_name, material_name) as String
	var material := StandardMaterial3D.new()
	material.albedo_texture = load("%s%s_color.jpg" % [TEXTURE_FOLDER, texture_name]) as Texture2D
	material.albedo_color = SOLID_TINTS.get(material_name, Color.WHITE) as Color
	material.normal_enabled = true
	material.normal_texture = load("%s%s_normal.jpg" % [TEXTURE_FOLDER, texture_name]) as Texture2D
	material.normal_scale = 1.3
	material.roughness = 0.88
	material.metallic_specular = 0.3
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material
