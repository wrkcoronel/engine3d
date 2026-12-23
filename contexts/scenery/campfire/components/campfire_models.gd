class_name CampfireModels
extends RefCounted

const FIRE_LAYER := 4
const MODEL_PATH := "res://contexts/scenery/campfire/models/campfire.glb"
const TEXTURE_FOLDER := "res://contexts/scenery/campfire/textures/"
const WOOD_SHADER_PATH := "res://contexts/scenery/campfire/materials/burning_wood.gdshader"

var _meshes := {}


func _init() -> void:
	var packed := load(MODEL_PATH) as PackedScene
	var root := packed.instantiate()
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		_meshes[String(mesh_node.name)] = mesh_node.mesh
	root.free()


func mesh_named(mesh_name: String) -> Mesh:
	return _meshes[mesh_name] as Mesh


static func plain_material(texture_name: String, tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.albedo_texture = _texture(texture_name + "_color.jpg")
	material.normal_enabled = true
	material.normal_texture = _texture(texture_name + "_normal.jpg")
	material.roughness = 0.92
	material.metallic_specular = 0.25
	return material


static func burning_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(WOOD_SHADER_PATH) as Shader
	material.set_shader_parameter("wood_color", _texture("firewood_color.jpg"))
	material.set_shader_parameter("wood_normal", _texture("firewood_normal.jpg"))
	return material


static func _texture(file_name: String) -> Texture2D:
	return load(TEXTURE_FOLDER + file_name) as Texture2D
