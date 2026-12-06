class_name TaperedBranch
extends RefCounted


static func append(
	surface: SurfaceTool,
	start: Vector3,
	end: Vector3,
	start_radius: float,
	end_radius: float,
	sides: int
) -> void:
	var direction := (end - start).normalized()
	var side_axis := _perpendicular(direction)
	var front_axis := direction.cross(side_axis)
	for side_index: int in sides:
		var angle_now := TAU * float(side_index) / float(sides)
		var angle_next := TAU * float(side_index + 1) / float(sides)
		var outward_now := side_axis * cos(angle_now) + front_axis * sin(angle_now)
		var outward_next := side_axis * cos(angle_next) + front_axis * sin(angle_next)
		var bottom_now := start + outward_now * start_radius
		var bottom_next := start + outward_next * start_radius
		var top_now := end + outward_now * end_radius
		var top_next := end + outward_next * end_radius
		_append_vertex(surface, bottom_now, outward_now)
		_append_vertex(surface, top_now, outward_now)
		_append_vertex(surface, top_next, outward_next)
		_append_vertex(surface, bottom_now, outward_now)
		_append_vertex(surface, top_next, outward_next)
		_append_vertex(surface, bottom_next, outward_next)


static func append_cap(
	surface: SurfaceTool, center: Vector3, facing: Vector3, radius: float, sides: int
) -> void:
	var side_axis := _perpendicular(facing)
	var front_axis := facing.cross(side_axis)
	for side_index: int in sides:
		var angle_now := TAU * float(side_index) / float(sides)
		var angle_next := TAU * float(side_index + 1) / float(sides)
		var outward_now := side_axis * cos(angle_now) + front_axis * sin(angle_now)
		var outward_next := side_axis * cos(angle_next) + front_axis * sin(angle_next)
		_append_vertex(surface, center, facing)
		_append_vertex(surface, center + outward_next * radius, facing)
		_append_vertex(surface, center + outward_now * radius, facing)


static func _append_vertex(surface: SurfaceTool, point: Vector3, normal: Vector3) -> void:
	surface.set_normal(normal)
	surface.add_vertex(point)


static func _perpendicular(direction: Vector3) -> Vector3:
	var helper := Vector3.UP
	if absf(direction.dot(Vector3.UP)) > 0.9:
		helper = Vector3.RIGHT
	return direction.cross(helper).normalized()
