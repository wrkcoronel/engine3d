class_name HouseLathe
extends RefCounted


static func build(profile: PackedVector2Array, sides: int) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var first_vertex := 0
	for segment_index: int in range(profile.size() - 1):
		var start := profile[segment_index]
		var end := profile[segment_index + 1]
		_append_band(surface, start, end, sides)
		_index_band(surface, first_vertex, sides)
		first_vertex += (sides + 1) * 2
	return surface.commit()


static func _append_band(surface: SurfaceTool, start: Vector2, end: Vector2, sides: int) -> void:
	var slope := end - start
	var outward := Vector2(slope.y, -slope.x).normalized()
	for side_index: int in range(sides + 1):
		var turn_amount := float(side_index) / float(sides)
		var angle := TAU * turn_amount
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		var normal := direction * outward.x + Vector3.UP * outward.y
		surface.set_normal(normal)
		surface.set_uv(Vector2(turn_amount, start.y))
		surface.add_vertex(direction * start.x + Vector3.UP * start.y)
		surface.set_normal(normal)
		surface.set_uv(Vector2(turn_amount, end.y))
		surface.add_vertex(direction * end.x + Vector3.UP * end.y)


static func _index_band(surface: SurfaceTool, first_vertex: int, sides: int) -> void:
	for side_index: int in range(sides):
		var start_now := first_vertex + side_index * 2
		var end_now := start_now + 1
		var start_next := start_now + 2
		var end_next := start_now + 3
		surface.add_index(start_now)
		surface.add_index(end_next)
		surface.add_index(end_now)
		surface.add_index(start_now)
		surface.add_index(start_next)
		surface.add_index(end_next)
