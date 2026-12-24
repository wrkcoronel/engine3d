class_name RoadSurface
extends RefCounted

const MATERIAL := preload("res://contexts/scenery/street/materials/asphalt.tres")
const STEP := 1.0
const EDGE_WIDTH := 0.5
const EDGE_DROP := 0.13
const CROWN_HEIGHT := 0.05
const ACROSS_SHARES: Array[float] = [-1.0, -0.6, -0.3, 0.0, 0.3, 0.6, 1.0]


static func build(path: Curve2D, surface_height: Callable, half_width: float) -> StaticBody3D:
	var mesh := _build_mesh(path, surface_height, half_width)
	var body := StaticBody3D.new()
	body.add_to_group("chao_duro")
	body.name = "Road"
	var surface := MeshInstance3D.new()
	surface.mesh = mesh
	surface.material_override = MATERIAL
	surface.set_instance_shader_parameter("half_width", half_width)
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(surface)
	var collision := CollisionShape3D.new()
	collision.shape = mesh.create_trimesh_shape()
	body.add_child(collision)
	return body


static func direction_at(path: Curve2D, distance_along: float) -> Vector2:
	var behind := path.sample_baked(maxf(distance_along - 1.0, 0.0))
	var ahead := path.sample_baked(minf(distance_along + 1.0, path.get_baked_length()))
	return behind.direction_to(ahead)


static func _build_mesh(path: Curve2D, surface_height: Callable, half_width: float) -> ArrayMesh:
	var columns := _columns(half_width)
	var row_count := floori(path.get_baked_length() / STEP) + 1
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in row_count:
		_add_row(surface, path, surface_height, columns, row * STEP)
	for row: int in row_count - 1:
		for column: int in columns.size() - 1:
			_add_quad(surface, columns.size(), column, row)
	surface.generate_normals()
	surface.generate_tangents()
	return surface.commit()


static func _columns(half_width: float) -> Array[Vector2]:
	var paved_half_width := half_width - EDGE_WIDTH
	var columns: Array[Vector2] = [Vector2(-half_width, -EDGE_DROP)]
	for share: float in ACROSS_SHARES:
		var crown := CROWN_HEIGHT * (1.0 - share * share)
		columns.append(Vector2(paved_half_width * share, crown))
	columns.append(Vector2(half_width, -EDGE_DROP))
	return columns


static func _add_row(
	surface: SurfaceTool,
	path: Curve2D,
	surface_height: Callable,
	columns: Array[Vector2],
	distance_along: float
) -> void:
	var center := path.sample_baked(distance_along)
	var outward := direction_at(path, distance_along).orthogonal()
	var center_height := surface_height.call(distance_along) as float
	for column: Vector2 in columns:
		var point := center + outward * column.x
		surface.set_uv(Vector2(column.x, distance_along))
		surface.add_vertex(Vector3(point.x, center_height + column.y, point.y))


static func _add_quad(surface: SurfaceTool, row_length: int, column: int, row: int) -> void:
	var here := row * row_length + column
	var beside := here + 1
	var ahead := here + row_length
	var ahead_beside := ahead + 1
	for index: int in [here, beside, ahead, beside, ahead_beside, ahead]:
		surface.add_index(index)
