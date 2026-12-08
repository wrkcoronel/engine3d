class_name HouseShell
extends RefCounted

const ROOF_BOTTOM := 2.94
const ROOF_TOP := 3.06
const ROOF_OVERHANG := 0.12
const FINISH_BOTTOM := 0.661
const FINISH_TOP := 0.665
const SKIRTING_INSET := 0.06
const SKIRTING_THICKNESS := 0.04
const MISSING_SKIRT_FROM := 1.2
const MISSING_SKIRT_TO := 2.2
const BEAM_X := -2.9
const POST_Z := -1.4


static func build(parts: HouseParts) -> void:
	_add_floor(parts)
	_add_floor_finishes(parts)
	_add_wall(parts, HouseOpening.Wall.FRONT)
	_add_wall(parts, HouseOpening.Wall.BACK)
	_add_wall(parts, HouseOpening.Wall.WEST)
	_add_wall(parts, HouseOpening.Wall.EAST)
	_add_ceiling(parts)
	_add_roof(parts)
	_add_skirting(parts)
	_add_piers(parts)
	_add_corner_trim(parts)


static func post_position() -> Vector3:
	return Vector3(BEAM_X, HouseLayout.FLOOR_TOP, POST_Z)


static func _add_floor(parts: HouseParts) -> void:
	var half_length := HouseLayout.HALF_LENGTH
	var half_width := HouseLayout.HALF_WIDTH
	var low := Vector3(-half_length, HouseLayout.FLOOR_BOTTOM, -half_width)
	var high := Vector3(half_length, HouseLayout.FLOOR_TOP, half_width)
	parts.solid_span("underside", low, high)


static func _add_floor_finishes(parts: HouseParts) -> void:
	var back := HouseLayout.inner_min_z()
	var front := HouseLayout.inner_max_z()
	var full_depth := Vector2(back, front)
	var living := Vector2(HouseLayout.inner_min_x(), HouseLayout.LIVING_EAST_X)
	var kitchen := Vector2(HouseLayout.LIVING_EAST_X, HouseLayout.KITCHEN_EAST_X)
	var bath := Vector2(HouseLayout.BATH_WEST_X, HouseLayout.BATH_EAST_X)
	var hall := Vector2(HouseLayout.KITCHEN_EAST_X, HouseLayout.BEDROOM_WEST_X)
	var bedroom := Vector2(HouseLayout.BEDROOM_WEST_X, HouseLayout.inner_max_x())
	_finish(parts, "carpet", living, full_depth)
	_finish(parts, "linoleum", kitchen, full_depth)
	_finish(parts, "linoleum", bath, Vector2(back, HouseLayout.BATH_FRONT_Z))
	_finish(parts, "carpet", hall, Vector2(HouseLayout.BATH_FRONT_Z, front))
	_finish(parts, "carpet_bedroom", bedroom, full_depth)
	var strip_center := Vector3(HouseLayout.LIVING_EAST_X, HouseLayout.FLOOR_TOP + 0.004, 0.0)
	parts.box("trim_aluminum", strip_center, Vector3(0.06, 0.008, front - back))


static func _finish(
	parts: HouseParts, material_name: String, x_span: Vector2, z_span: Vector2
) -> void:
	var low := Vector3(x_span.x, FINISH_BOTTOM, z_span.x)
	var high := Vector3(x_span.y, FINISH_TOP, z_span.y)
	parts.span(material_name, low, high)


static func _add_wall(parts: HouseParts, wall: HouseOpening.Wall) -> void:
	var span := HouseLayout.wall_span(wall)
	var holes: Array[Rect2] = []
	for opening: HouseOpening in HouseLayout.openings_on(wall):
		holes.append(opening.hole())
	var bottom := HouseLayout.FLOOR_BOTTOM
	var pieces := HouseWalls.segments(span.x, span.y, bottom, ROOF_BOTTOM, holes)
	for piece: Rect2 in pieces:
		_add_siding_piece(parts, wall, piece)
		_add_skin_pieces(parts, wall, piece)
		_add_baseboard(parts, wall, piece)


static func _add_siding_piece(parts: HouseParts, wall: HouseOpening.Wall, piece: Rect2) -> void:
	var siding_depth := HouseLayout.WALL_THICKNESS - HouseLayout.SKIN_THICKNESS
	var siding := HouseWalls.wall_box(wall, piece, 0.0, siding_depth)
	parts.span("siding", siding.position, siding.end)
	var whole_wall := HouseWalls.wall_box(wall, piece, 0.0, HouseLayout.WALL_THICKNESS)
	parts.collider(whole_wall.get_center(), whole_wall.size)


static func _add_skin_pieces(parts: HouseParts, wall: HouseOpening.Wall, piece: Rect2) -> void:
	var inside := piece.intersection(_interior_face(wall))
	if inside.size.x <= 0.0 or inside.size.y <= 0.0:
		return
	var skin_from := HouseLayout.WALL_THICKNESS - HouseLayout.SKIN_THICKNESS
	var skin_to := HouseLayout.WALL_THICKNESS
	for skin_piece: Rect2 in HouseWalls.split_at(inside, HouseLayout.skin_breaks(wall)):
		var material_name := HouseLayout.skin_material(wall, skin_piece.get_center().x)
		var skin := HouseWalls.wall_box(wall, skin_piece, skin_from, skin_to)
		parts.span(material_name, skin.position, skin.end)


static func _add_baseboard(parts: HouseParts, wall: HouseOpening.Wall, piece: Rect2) -> void:
	var inside := piece.intersection(_interior_face(wall))
	var board_top := HouseLayout.FLOOR_TOP + 0.07
	var board := HouseWalls.clip_height(inside, HouseLayout.FLOOR_TOP, board_top)
	if board.size.x <= 0.0 or board.size.y <= 0.0:
		return
	var depth_from := HouseLayout.WALL_THICKNESS
	var board_box := HouseWalls.wall_box(wall, board, depth_from, depth_from + 0.012)
	parts.span("trim_wood", board_box.position, board_box.end)


static func _interior_face(wall: HouseOpening.Wall) -> Rect2:
	var from_along := HouseLayout.inner_min_z()
	var to_along := HouseLayout.inner_max_z()
	if HouseWalls.runs_along_x(wall):
		from_along = HouseLayout.inner_min_x()
		to_along = HouseLayout.inner_max_x()
	var face_length := to_along - from_along
	return Rect2(from_along, HouseLayout.FLOOR_TOP, face_length, HouseLayout.ROOM_HEIGHT)


static func _add_ceiling(parts: HouseParts) -> void:
	var ceiling := HouseLayout.ceiling_y()
	var low := Vector3(HouseLayout.inner_min_x(), ceiling, HouseLayout.inner_min_z())
	var high := Vector3(HouseLayout.inner_max_x(), ROOF_BOTTOM, HouseLayout.inner_max_z())
	parts.solid_span("ceiling", low, high)
	var beam_bottom := ceiling - 0.18
	var beam_low := Vector3(BEAM_X - 0.1, beam_bottom, HouseLayout.inner_min_z())
	var beam_high := Vector3(BEAM_X + 0.1, ceiling, HouseLayout.inner_max_z())
	parts.span("wood_post", beam_low, beam_high)
	var post_low := Vector3(BEAM_X - 0.05, HouseLayout.FLOOR_TOP, POST_Z - 0.05)
	var post_high := Vector3(BEAM_X + 0.05, beam_bottom, POST_Z + 0.05)
	parts.solid_span("wood_post", post_low, post_high)


static func _add_roof(parts: HouseParts) -> void:
	var half_length := HouseLayout.HALF_LENGTH + ROOF_OVERHANG
	var half_width := HouseLayout.HALF_WIDTH + ROOF_OVERHANG
	var low := Vector3(-half_length, ROOF_BOTTOM, -half_width)
	var high := Vector3(half_length, ROOF_TOP, half_width)
	parts.solid_span("roof", low, high)
	var crown_low := Vector3(-half_length, ROOF_TOP, -1.2)
	var crown_high := Vector3(half_length, ROOF_TOP + 0.04, 1.2)
	parts.span("roof", crown_low, crown_high)
	var edge_height := ROOF_TOP - 0.02
	for side: float in [-1.0, 1.0]:
		var edge_center := Vector3(0.0, edge_height, side * half_width)
		parts.box("trim_aluminum", edge_center, Vector3(half_length * 2.0, 0.1, 0.03))
		var end_center := Vector3(side * half_length, edge_height, 0.0)
		parts.box("trim_aluminum", end_center, Vector3(0.03, 0.1, half_width * 2.0))
	parts.cylinder("rust_metal", Vector3(-3.5, ROOF_TOP, 0.4), 0.16, 0.22)
	parts.cylinder("rust_metal", Vector3(1.9, ROOF_TOP, -0.8), 0.05, 0.45)
	parts.cylinder("rust_metal", Vector3(3.6, ROOF_TOP, -0.6), 0.04, 0.3)
	_add_antenna(parts)


static func _add_antenna(parts: HouseParts) -> void:
	var foot := Vector3(6.4, ROOF_TOP, 1.2)
	var mast_top := foot + Vector3(0.0, 1.7, 0.0)
	parts.rod("rust_metal", foot, mast_top, 0.022)
	for bar_index: int in range(5):
		var height := 1.0 + float(bar_index) * 0.16
		var half_bar := 0.55 - float(bar_index) * 0.08
		var bar_center := foot + Vector3(0.0, height, 0.0)
		var bar_start := bar_center + Vector3(-half_bar, 0.0, 0.08)
		var bar_end := bar_center + Vector3(half_bar, 0.0, -0.08)
		parts.rod("rust_metal", bar_start, bar_end, 0.008)
	var loose_wire_end := mast_top + Vector3(0.3, -0.45, 0.2)
	parts.rod("rust_metal", mast_top, loose_wire_end, 0.006)


static func _add_skirting(parts: HouseParts) -> void:
	var outer_z := HouseLayout.HALF_WIDTH - SKIRTING_INSET
	var inner_z := outer_z - SKIRTING_THICKNESS
	var outer_x := HouseLayout.HALF_LENGTH - SKIRTING_INSET
	var inner_x := outer_x - SKIRTING_THICKNESS
	var top := HouseLayout.FLOOR_BOTTOM
	parts.solid_span("skirting", Vector3(-outer_x, 0.0, inner_z), Vector3(outer_x, top, outer_z))
	var back_left_end := Vector3(MISSING_SKIRT_FROM, top, -inner_z)
	parts.solid_span("skirting", Vector3(-outer_x, 0.0, -outer_z), back_left_end)
	var back_right_start := Vector3(MISSING_SKIRT_TO, 0.0, -outer_z)
	parts.solid_span("skirting", back_right_start, Vector3(outer_x, top, -inner_z))
	parts.solid_span("skirting", Vector3(-outer_x, 0.0, -outer_z), Vector3(-inner_x, top, outer_z))
	parts.solid_span("skirting", Vector3(inner_x, 0.0, -outer_z), Vector3(outer_x, top, outer_z))
	var gap_width := MISSING_SKIRT_TO - MISSING_SKIRT_FROM
	var gap_center := Vector3(MISSING_SKIRT_FROM + gap_width * 0.5, top * 0.5, -outer_z)
	parts.collider(gap_center, Vector3(gap_width, top, 0.1))
	var fallen_center := Vector3(1.75, 0.03, -outer_z - 0.45)
	var fallen_turn := Vector3(-1.45, 0.25, 0.0)
	parts.turned_box("skirting", fallen_center, Vector3(0.95, 0.48, 0.03), fallen_turn)


static func _add_piers(parts: HouseParts) -> void:
	var block_size := Vector3(0.4, 0.2, 0.2)
	for pier_x: float in [-5.5, -2.0, 1.4, 2.4, 5.5]:
		for pier_z: float in [-1.4, 1.4]:
			var base := Vector3(pier_x, 0.1, pier_z)
			parts.box("concrete_block", base, block_size)
			parts.box("concrete_block", base + Vector3(0.0, 0.2, 0.0), block_size)
			parts.box("wood_deck", base + Vector3(0.0, 0.33, 0.0), Vector3(0.3, 0.06, 0.18))
	var pipe_bend := Vector3(3.2, 0.24, -1.0)
	parts.rod("plastic_grey", Vector3(-1.0, 0.3, -1.0), pipe_bend, 0.05)
	parts.rod("plastic_grey", pipe_bend, Vector3(3.2, 0.0, -1.0), 0.05)


static func _add_corner_trim(parts: HouseParts) -> void:
	var height := ROOF_BOTTOM - HouseLayout.FLOOR_BOTTOM
	var middle_y := HouseLayout.FLOOR_BOTTOM + height * 0.5
	for corner_x: float in [-HouseLayout.HALF_LENGTH, HouseLayout.HALF_LENGTH]:
		for corner_z: float in [-HouseLayout.HALF_WIDTH, HouseLayout.HALF_WIDTH]:
			var corner := Vector3(corner_x, middle_y, corner_z)
			parts.box("trim_aluminum", corner, Vector3(0.05, height, 0.05))
