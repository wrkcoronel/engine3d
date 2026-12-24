class_name StreetProps
extends RefCounted

const MODELS := preload("res://contexts/scenery/street/models/street_props.glb")
const MATERIAL_FOLDER := "res://contexts/scenery/street/materials/"

static var _meshes := {}


static func mesh_named(mesh_name: String) -> Mesh:
	if _meshes.is_empty():
		_read_models()
	return _meshes[mesh_name] as Mesh


static func _read_models() -> void:
	var models := MODELS.instantiate()
	for node: Node in models.find_children("*", "MeshInstance3D"):
		var mesh := (node as MeshInstance3D).mesh
		for surface: int in mesh.get_surface_count():
			var material_name := mesh.surface_get_material(surface).resource_name
			var material := load(MATERIAL_FOLDER + material_name + ".tres") as Material
			mesh.surface_set_material(surface, material)
		_meshes[String(node.name)] = mesh
	models.free()
