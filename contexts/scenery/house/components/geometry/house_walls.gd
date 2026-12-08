class_name HouseWalls
extends RefCounted

const SMALLEST_PIECE := 0.001


static func segments(
	span_min: float, span_max: float, bottom: float, top: float, holes: Array[Rect2]
) -> Array[Rect2]:
	var sorted_holes: Array[Rect2] = []
	sorted_holes.append_array(holes)
	sorted_holes.sort_custom(
		func(first: Rect2, second: Rect2) -> bool: return first.position.x < second.position.x
	)
	var pieces: Array[Rect2] = []
	var cursor := span_min
	for hole: Rect2 in sorted_holes:
		_add_piece(pieces, Vector2(cursor, hole.position.x), Vector2(bottom, top))
		var hole_span := Vector2(hole.position.x, hole.end.x)
		_add_piece(pieces, hole_span, Vector2(bottom, hole.position.y))
		_add_piece(pieces, hole_span, Vector2(hole.end.y, top))
		cursor = hole.end.x
	_add_piece(pieces, Vector2(cursor, span_max), Vector2(bottom, top))
	return pieces


static func split_at(piece: Rect2, breaks: PackedFloat32Array) -> Array[Rect2]:
	var pieces: Array[Rect2] = []
	var cursor := piece.position.x
	var height_span := Vector2(piece.position.y, piece.end.y)
	for break_point: float in breaks:
		if break_point <= cursor or break_point >= piece.end.x:
			continue
		_add_piece(pieces, Vector2(cursor, break_point), height_span)
		cursor = break_point
	_add_piece(pieces, Vector2(cursor, piece.end.x), height_span)
	return pieces


static func clip_height(piece: Rect2, lowest: float, highest: float) -> Rect2:
	var bottom := maxf(piece.position.y, lowest)
	var top := minf(piece.end.y, highest)
	if top <= bottom:
		return Rect2()
	return Rect2(piece.position.x, bottom, piece.size.x, top - bottom)


static func wall_box(
	wall: HouseOpening.Wall, piece: Rect2, depth_from: float, depth_to: float
) -> AABB:
	var outer_face := outer_coordinate(wall)
	var inward_sign := inward_direction(wall).x + inward_direction(wall).z
	var first_depth := outer_face + inward_sign * depth_from
	var second_depth := outer_face + inward_sign * depth_to
	var depth_low := minf(first_depth, second_depth)
	var depth_size := absf(second_depth - first_depth)
	if runs_along_x(wall):
		var low_corner := Vector3(piece.position.x, piece.position.y, depth_low)
		return AABB(low_corner, Vector3(piece.size.x, piece.size.y, depth_size))
	var side_corner := Vector3(depth_low, piece.position.y, piece.position.x)
	return AABB(side_corner, Vector3(depth_size, piece.size.y, piece.size.x))


static func point_on_wall(
	wall: HouseOpening.Wall, along: float, height: float, depth: float
) -> Vector3:
	var outer_face := outer_coordinate(wall)
	var depth_coordinate := (
		outer_face + (inward_direction(wall).x + inward_direction(wall).z) * depth
	)
	if runs_along_x(wall):
		return Vector3(along, height, depth_coordinate)
	return Vector3(depth_coordinate, height, along)


static func runs_along_x(wall: HouseOpening.Wall) -> bool:
	return wall == HouseOpening.Wall.FRONT or wall == HouseOpening.Wall.BACK


static func outer_coordinate(wall: HouseOpening.Wall) -> float:
	if wall == HouseOpening.Wall.FRONT:
		return HouseLayout.HALF_WIDTH
	if wall == HouseOpening.Wall.BACK:
		return -HouseLayout.HALF_WIDTH
	if wall == HouseOpening.Wall.WEST:
		return -HouseLayout.HALF_LENGTH
	return HouseLayout.HALF_LENGTH


static func inward_direction(wall: HouseOpening.Wall) -> Vector3:
	if wall == HouseOpening.Wall.FRONT:
		return Vector3(0.0, 0.0, -1.0)
	if wall == HouseOpening.Wall.BACK:
		return Vector3(0.0, 0.0, 1.0)
	if wall == HouseOpening.Wall.WEST:
		return Vector3(1.0, 0.0, 0.0)
	return Vector3(-1.0, 0.0, 0.0)


static func along_direction(wall: HouseOpening.Wall) -> Vector3:
	if runs_along_x(wall):
		return Vector3(1.0, 0.0, 0.0)
	return Vector3(0.0, 0.0, 1.0)


static func _add_piece(pieces: Array[Rect2], along_span: Vector2, height_span: Vector2) -> void:
	var width := along_span.y - along_span.x
	var height := height_span.y - height_span.x
	if width <= SMALLEST_PIECE or height <= SMALLEST_PIECE:
		return
	pieces.append(Rect2(along_span.x, height_span.x, width, height))
