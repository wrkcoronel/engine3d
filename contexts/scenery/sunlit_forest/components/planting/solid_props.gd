class_name SolidProps
extends StaticBody3D

var _shapes := {}


func add_prop(mesh_name: String, mesh: Mesh, placement: Transform3D) -> void:
	if not _shapes.has(mesh_name):
		_shapes[mesh_name] = mesh.create_trimesh_shape()
	var collision := CollisionShape3D.new()
	collision.shape = _shapes[mesh_name] as Shape3D
	collision.transform = placement
	add_child(collision)
