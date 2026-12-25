class_name ForestFloor
extends RefCounted

const MESH_NAME := "FloorMesh"
const SAMPLE_GAP := 1.0


static func build(terrain: ForestTerrain, material: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Ground"
	var heights := _sample_heights(terrain)
	body.add_child(_build_mesh(terrain, heights, material))
	body.add_child(_build_collision(terrain, heights))
	return body


static func samples_per_side(terrain: ForestTerrain) -> Vector2i:
	var samples_x := roundi(terrain.area_size.x) + 1
	var samples_z := roundi(terrain.area_size.y) + 1
	return Vector2i(samples_x, samples_z)


static func sample_point(terrain: ForestTerrain, column: int, row: int) -> Vector2:
	var corner := -terrain.area_size * 0.5
	return corner + Vector2(float(column), float(row))


static func _sample_heights(terrain: ForestTerrain) -> PackedFloat32Array:
	var samples := samples_per_side(terrain)
	var heights := PackedFloat32Array()
	for row: int in samples.y:
		for column: int in samples.x:
			heights.append(terrain.height_at(sample_point(terrain, column, row)))
	return heights


static func _normal_from(heights: PackedFloat32Array, row_length: int, index: int) -> Vector3:
	var slope_x := heights[index - 1] - heights[index + 1]
	var slope_z := heights[index - row_length] - heights[index + row_length]
	return Vector3(slope_x, SAMPLE_GAP * 2.0, slope_z).normalized()


static func _is_on_the_border(samples: Vector2i, column: int, row: int) -> bool:
	if column == 0 or column == samples.x - 1:
		return true
	return row == 0 or row == samples.y - 1


static func _build_mesh(
	terrain: ForestTerrain, heights: PackedFloat32Array, material: Material
) -> MeshInstance3D:
	var samples := samples_per_side(terrain)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in samples.y:
		for column: int in samples.x:
			var point := sample_point(terrain, column, row)
			var index := row * samples.x + column
			if _is_on_the_border(samples, column, row):
				surface.set_normal(terrain.normal_at(point))
			else:
				surface.set_normal(_normal_from(heights, samples.x, index))
			surface.add_vertex(Vector3(point.x, heights[index], point.y))
	for row: int in samples.y - 1:
		for column: int in samples.x - 1:
			_add_quad_indices(surface, samples.x, column, row)
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = MESH_NAME
	mesh_node.mesh = surface.commit()
	mesh_node.material_override = material
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh_node


static func _add_quad_indices(surface: SurfaceTool, row_length: int, column: int, row: int) -> void:
	var top_left := row * row_length + column
	var top_right := top_left + 1
	var bottom_left := top_left + row_length
	var bottom_right := bottom_left + 1
	surface.add_index(top_left)
	surface.add_index(top_right)
	surface.add_index(bottom_left)
	surface.add_index(top_right)
	surface.add_index(bottom_right)
	surface.add_index(bottom_left)


static func _build_collision(
	terrain: ForestTerrain, heights: PackedFloat32Array
) -> CollisionShape3D:
	var samples := samples_per_side(terrain)
	var shape := HeightMapShape3D.new()
	shape.map_width = samples.x
	shape.map_depth = samples.y
	shape.map_data = heights
	var collision := CollisionShape3D.new()
	collision.name = "Collision"
	collision.shape = shape
	return collision
