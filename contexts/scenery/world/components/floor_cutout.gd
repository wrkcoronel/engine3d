class_name FloorCutout
extends RefCounted

const FLOOR_EXTENT := 1500.0
const FLOOR_THICKNESS := 1.0


static func cut_hole(floor_body: StaticBody3D, hole: Rect2) -> void:
	if floor_body == null:
		return
	_apply_shader_cutout(floor_body, hole)
	_replace_floor_collision(floor_body, hole)


static func _apply_shader_cutout(floor_body: StaticBody3D, hole: Rect2) -> void:
	var mesh_node := floor_body.get_node_or_null("Mesh") as MeshInstance3D
	if mesh_node == null:
		return
	var base_material := mesh_node.get_active_material(0) as ShaderMaterial
	if base_material == null:
		return
	var unique_material := base_material.duplicate() as ShaderMaterial
	var rect_param := Vector4(hole.position.x, hole.position.y, hole.end.x, hole.end.y)
	unique_material.set_shader_parameter("cutout_rect", rect_param)
	mesh_node.material_override = unique_material


static func _replace_floor_collision(floor_body: StaticBody3D, hole: Rect2) -> void:
	var old_collision := floor_body.get_node_or_null("Collision") as CollisionShape3D
	if old_collision != null:
		old_collision.disabled = true
		old_collision.queue_free()
	var local_min := Vector2(
		hole.position.x - floor_body.global_position.x,
		hole.position.y - floor_body.global_position.z
	)
	var local_max := Vector2(
		hole.end.x - floor_body.global_position.x, hole.end.y - floor_body.global_position.z
	)
	_add_strip(floor_body, -FLOOR_EXTENT, local_min.x, -FLOOR_EXTENT, FLOOR_EXTENT)
	_add_strip(floor_body, local_max.x, FLOOR_EXTENT, -FLOOR_EXTENT, FLOOR_EXTENT)
	_add_strip(floor_body, local_min.x, local_max.x, -FLOOR_EXTENT, local_min.y)
	_add_strip(floor_body, local_min.x, local_max.x, local_max.y, FLOOR_EXTENT)


static func _add_strip(
	floor_body: StaticBody3D, min_x: float, max_x: float, min_z: float, max_z: float
) -> void:
	var width := max_x - min_x
	var depth := max_z - min_z
	if width <= 0.0 or depth <= 0.0:
		return
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, FLOOR_THICKNESS, depth)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3((min_x + max_x) * 0.5, 0.0, (min_z + max_z) * 0.5)
	floor_body.add_child(collision)
