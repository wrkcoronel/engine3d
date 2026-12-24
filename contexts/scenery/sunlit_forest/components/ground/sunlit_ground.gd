class_name SunlitGround
extends RefCounted

const SHADER_PATH := "res://contexts/scenery/sunlit_forest/materials/sunlit_ground.gdshader"
const TEXTURE_FOLDER := "res://contexts/scenery/sunlit_forest/textures/"
const LAYER_NAMES: Array[String] = ["ground_plants", "ground_mossy", "ground_leaves"]
const TRAIL_FIELD_RESOLUTION := 360


static func build(terrain: SunlitTerrain) -> StaticBody3D:
	return ForestFloor.build(terrain, _build_material(terrain))


static func _build_material(terrain: SunlitTerrain) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(SHADER_PATH) as Shader
	for layer_name: String in LAYER_NAMES:
		_add_layer_textures(material, layer_name)
	var trail_field := terrain.trail.distance_texture(terrain.area_size, TRAIL_FIELD_RESOLUTION)
	material.set_shader_parameter("trail_distance", trail_field)
	material.set_shader_parameter("trail_range", SunlitTrail.FIELD_RANGE)
	material.set_shader_parameter("area_size", terrain.area_size)
	return material


static func _add_layer_textures(material: ShaderMaterial, layer_name: String) -> void:
	for map_name: String in ["color", "normal", "occlusion_roughness_height"]:
		var parameter := "%s_%s" % [layer_name, map_name]
		var texture := load(TEXTURE_FOLDER + parameter + ".jpg") as Texture2D
		material.set_shader_parameter(parameter, texture)
