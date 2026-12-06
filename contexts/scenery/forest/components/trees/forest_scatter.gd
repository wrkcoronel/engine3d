class_name ForestScatter
extends RefCounted

const ATTEMPTS_PER_POINT := 8


static func scatter_points(
	area: Rect2,
	wanted_count: int,
	min_spacing: float,
	path_points: PackedVector2Array,
	path_half_width: float,
	random: RandomNumberGenerator
) -> PackedVector2Array:
	var placed := PackedVector2Array()
	var spacing_grid := {}
	var attempts_left := wanted_count * ATTEMPTS_PER_POINT
	while placed.size() < wanted_count and attempts_left > 0:
		attempts_left -= 1
		var candidate_x := random.randf_range(area.position.x, area.end.x)
		var candidate_z := random.randf_range(area.position.y, area.end.y)
		var candidate := Vector2(candidate_x, candidate_z)
		if is_on_path(candidate, path_points, path_half_width):
			continue
		if _is_too_close(candidate, spacing_grid, min_spacing):
			continue
		placed.append(candidate)
		_remember(candidate, spacing_grid, min_spacing)
	return placed


static func is_on_path(
	point: Vector2, path_points: PackedVector2Array, path_half_width: float
) -> bool:
	for point_index: int in path_points.size() - 1:
		var segment_start := path_points[point_index]
		var segment_end := path_points[point_index + 1]
		var closest := Geometry2D.get_closest_point_to_segment(point, segment_start, segment_end)
		if point.distance_to(closest) < path_half_width:
			return true
	return false


static func without_clearing(
	points: PackedVector2Array, center: Vector2, radius: float
) -> PackedVector2Array:
	var kept := PackedVector2Array()
	for point: Vector2 in points:
		if point.distance_to(center) >= radius:
			kept.append(point)
	return kept


static func cell_of(point: Vector2, cell_size: float) -> Vector2i:
	var cell_x := floori(point.x / cell_size)
	var cell_z := floori(point.y / cell_size)
	return Vector2i(cell_x, cell_z)


static func group_by_cell(points: PackedVector2Array, cell_size: float) -> Dictionary:
	var groups := {}
	for point: Vector2 in points:
		var cell := cell_of(point, cell_size)
		if not groups.has(cell):
			groups[cell] = PackedVector2Array()
		var cell_points := groups[cell] as PackedVector2Array
		cell_points.append(point)
		groups[cell] = cell_points
	return groups


static func _remember(point: Vector2, spacing_grid: Dictionary, min_spacing: float) -> void:
	if min_spacing <= 0.0:
		return
	var cell := cell_of(point, min_spacing)
	if not spacing_grid.has(cell):
		spacing_grid[cell] = []
	var cell_points := spacing_grid[cell] as Array
	cell_points.append(point)


static func _is_too_close(candidate: Vector2, spacing_grid: Dictionary, min_spacing: float) -> bool:
	if min_spacing <= 0.0:
		return false
	var center_cell := cell_of(candidate, min_spacing)
	for offset_z: int in range(-1, 2):
		for offset_x: int in range(-1, 2):
			var neighbor_cell := center_cell + Vector2i(offset_x, offset_z)
			var neighbors := spacing_grid.get(neighbor_cell, []) as Array
			for existing_value: Variant in neighbors:
				var existing := existing_value as Vector2
				if candidate.distance_to(existing) < min_spacing:
					return true
	return false
