class_name ForestFloor
extends RefCounted

const SHADER_PATH := "res://contexts/scenery/forest/materials/forest_floor.gdshader"
const LITTER_FOLDER := "res://assets/textures/forest_leaf_litter/"


static func build(terrain: ForestTerrain) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.add_child(_build_mesh(terrain))
	body.add_child(_build_collision(terrain))
	return body


static func samples_per_side(terrain: ForestTerrain) -> Vector2i:
	var samples_x := roundi(terrain.area_size.x) + 1
	var samples_z := roundi(terrain.area_size.y) + 1
	return Vector2i(samples_x, samples_z)


static func sample_point(terrain: ForestTerrain, column: int, row: int) -> Vector2:
	var corner := -terrain.area_size * 0.5
	return corner + Vector2(float(column), float(row))


static func _build_mesh(terrain: ForestTerrain) -> MeshInstance3D:
	var samples := samples_per_side(terrain)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in samples.y:
		for column: int in samples.x:
			var point := sample_point(terrain, column, row)
			surface.set_normal(terrain.normal_at(point))
			surface.add_vertex(Vector3(point.x, terrain.height_at(point), point.y))
	for row: int in samples.y - 1:
		for column: int in samples.x - 1:
			_add_quad_indices(surface, samples.x, column, row)
	var material := ShaderMaterial.new()
	material.shader = load(SHADER_PATH) as Shader
	material.set_shader_parameter("half_size", terrain.area_size * 0.5)
	_add_litter_textures(material)
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = "LeafLitter"
	mesh_node.mesh = surface.commit()
	mesh_node.material_override = material
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh_node


static func _add_litter_textures(material: ShaderMaterial) -> void:
	var textures := PbrTextureSet.load_folder(LITTER_FOLDER)
	material.set_shader_parameter("litter_color", textures.color)
	material.set_shader_parameter("litter_normal", textures.normal)
	material.set_shader_parameter("litter_roughness", textures.roughness)
	material.set_shader_parameter("litter_occlusion", textures.ambient_occlusion)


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


static func _build_collision(terrain: ForestTerrain) -> CollisionShape3D:
	var samples := samples_per_side(terrain)
	var heights := PackedFloat32Array()
	for row: int in samples.y:
		for column: int in samples.x:
			var point := sample_point(terrain, column, row)
			heights.append(terrain.height_at(point))
	var shape := HeightMapShape3D.new()
	shape.map_width = samples.x
	shape.map_depth = samples.y
	shape.map_data = heights
	var collision := CollisionShape3D.new()
	collision.name = "Collision"
	collision.shape = shape
	return collision
