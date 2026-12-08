class_name HousePart
extends RefCounted

var material_name: String
var mesh: Mesh
var placement: Transform3D


func _init(part_material: String, part_mesh: Mesh, part_placement: Transform3D) -> void:
	material_name = part_material
	mesh = part_mesh
	placement = part_placement
