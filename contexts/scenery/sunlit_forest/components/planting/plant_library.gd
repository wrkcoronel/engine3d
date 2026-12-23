class_name PlantLibrary
extends RefCounted

const MODEL_FOLDER := "res://contexts/scenery/sunlit_forest/models/"
const MODEL_FILES: Array[String] = [
	"pine_a.glb", "pine_b.glb", "pine_c.glb", "broadleaf.glb", "young.glb", "undergrowth.glb"
]

var _meshes := {}
var _materials := PlantMaterials.new()


func _init(is_night: bool = false) -> void:
	_materials.is_night = is_night
	for file_name: String in MODEL_FILES:
		_collect_meshes(MODEL_FOLDER + file_name)


func mesh_named(mesh_name: String) -> Mesh:
	return _meshes.get(mesh_name) as Mesh


func has_mesh(mesh_name: String) -> bool:
	return _meshes.has(mesh_name)


func _collect_meshes(path: String) -> void:
	var packed := load(path) as PackedScene
	var root := packed.instantiate()
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		var mesh := mesh_node.mesh
		_dress(mesh)
		_meshes[String(mesh_node.name)] = mesh
	root.free()


func _dress(mesh: Mesh) -> void:
	for surface_index: int in mesh.get_surface_count():
		var imported := mesh.surface_get_material(surface_index)
		if imported == null:
			continue
		var material := _materials.material_named(imported.resource_name)
		mesh.surface_set_material(surface_index, material)
