class_name ForestCell
extends Node3D

var _counts := {}
var _collision_body: StaticBody3D


func count_of(label: String) -> int:
	return _counts.get(label, 0) as int


func add_layer(
	layer: ForestLayer,
	points: PackedVector2Array,
	terrain: ForestTerrain,
	random: RandomNumberGenerator
) -> void:
	if points.is_empty():
		return
	_counts[layer.label] = points.size()
	var groups := _transforms_by_variant(layer, points, terrain, random)
	for variant_index: int in groups.size():
		var transforms := groups[variant_index]
		if transforms.is_empty():
			continue
		_add_near_level(layer, variant_index, transforms)
		if layer.has_far_level():
			_add_far_level(layer, variant_index, transforms)
		if layer.has_collision():
			_add_collisions(layer, transforms)


func _transforms_by_variant(
	layer: ForestLayer,
	points: PackedVector2Array,
	terrain: ForestTerrain,
	random: RandomNumberGenerator
) -> Array[Array]:
	var groups: Array[Array] = []
	for _variant_index: int in layer.meshes.size():
		groups.append([])
	for point: Vector2 in points:
		var variant_index := random.randi_range(0, layer.meshes.size() - 1)
		groups[variant_index].append(_placement(layer, point, terrain, random))
	return groups


func _placement(
	layer: ForestLayer, point: Vector2, terrain: ForestTerrain, random: RandomNumberGenerator
) -> Transform3D:
	var size_scale := random.randf_range(layer.min_scale, layer.max_scale)
	var turned := Basis(Vector3.UP, random.randf_range(0.0, TAU))
	if layer.follows_slope:
		var slope := Basis(Quaternion(Vector3.UP, terrain.normal_at(point)))
		turned = slope * turned
	var final_basis := turned.scaled(Vector3.ONE * size_scale)
	var ground_height := terrain.height_at(point)
	var height := ground_height - layer.sink_depth * size_scale
	return Transform3D(final_basis, Vector3(point.x, height, point.y))


func _add_near_level(layer: ForestLayer, variant_index: int, transforms: Array) -> void:
	var instance := _multimesh_instance(layer.meshes[variant_index], transforms, layer)
	if not layer.casts_shadow:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visibility_range_end = layer.near_distance
	add_child(instance)


func _add_far_level(layer: ForestLayer, variant_index: int, transforms: Array) -> void:
	var instance := _multimesh_instance(layer.far_meshes[variant_index], transforms, layer)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visibility_range_begin = layer.near_distance
	instance.visibility_range_end = layer.far_distance
	add_child(instance)


func _multimesh_instance(
	mesh: ArrayMesh, transforms: Array, layer: ForestLayer
) -> MultiMeshInstance3D:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for instance_index: int in transforms.size():
		var placement := transforms[instance_index] as Transform3D
		multimesh.set_instance_transform(instance_index, placement)
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.material_override = layer.material
	return instance


func _add_collisions(layer: ForestLayer, transforms: Array) -> void:
	if _collision_body == null:
		_collision_body = StaticBody3D.new()
		_collision_body.name = "Trunks"
		add_child(_collision_body)
	var shape := CylinderShape3D.new()
	shape.radius = layer.collision_radius
	shape.height = layer.collision_height
	var half_height := layer.collision_height * 0.5
	for placement_value: Variant in transforms:
		var placement := placement_value as Transform3D
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = placement.origin + Vector3(0.0, half_height, 0.0)
		_collision_body.add_child(collision)
