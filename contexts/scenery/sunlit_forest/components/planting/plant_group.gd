class_name PlantGroup
extends RefCounted

var mesh: Mesh
var placements: Array[Transform3D] = []
var origin := Vector3.ZERO
var bounds := AABB()
var view_begin := 0.0
var view_end := 0.0
var casts_shadow := false
var layers := 1

var _node: Node3D


func is_shown() -> bool:
	return _node != null


func measure() -> AABB:
	var mesh_bounds := mesh.get_aabb()
	var measured := placements[0] * mesh_bounds
	for placement: Transform3D in placements:
		measured = measured.merge(placement * mesh_bounds)
	return measured


func distance_to(viewer: Vector3) -> float:
	return viewer.distance_to(origin + bounds.get_center())


func show_in(parent: Node3D) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = placements.size()
	for index: int in placements.size():
		multimesh.set_instance_transform(index, placements[index])
	var plants := MultiMeshInstance3D.new()
	plants.multimesh = multimesh
	plants.position = origin
	plants.custom_aabb = bounds
	plants.visibility_range_begin = view_begin
	plants.visibility_range_end = view_end
	plants.layers = layers
	if not casts_shadow:
		plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(plants)
	_node = plants


func remove() -> void:
	_node.queue_free()
	_node = null
