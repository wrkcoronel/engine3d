class_name HousePartitions
extends RefCounted

const SKIN := 0.012
const CASING_WIDTH := 0.06
const CASING_DEPTH := 0.015
const BATH_DOOR_FROM_X := 3.0
const BATH_DOOR_TO_X := 3.95
const BEDROOM_DOOR_FROM_Z := 1.05
const BEDROOM_DOOR_TO_Z := 2.05
const DOOR_SIZE := Vector3(0.93, 1.98, 0.036)


static func build(parts: HouseParts) -> void:
	_add_kitchen_bath_wall(parts)
	_add_hall_header(parts)
	_add_bath_hall_wall(parts)
	_add_bedroom_wall(parts)
	_add_door_casings(parts)
	_add_doors(parts)


static func _add_kitchen_bath_wall(parts: HouseParts) -> void:
	var kitchen_face := HouseLayout.KITCHEN_EAST_X
	var bath_face := HouseLayout.BATH_WEST_X
	var z_span := Vector2(HouseLayout.inner_min_z(), HouseLayout.BATH_FRONT_Z)
	var piece := _full_height(z_span.x, z_span.y)
	_box_along_z(parts, "wallpaper", piece, Vector2(kitchen_face, bath_face - SKIN))
	_box_along_z(parts, "bath_wall", piece, Vector2(bath_face - SKIN, bath_face))
	_collide_along_z(parts, piece, Vector2(kitchen_face, bath_face))


static func _add_hall_header(parts: HouseParts) -> void:
	var header_bottom := HouseLayout.FLOOR_TOP + HouseLayout.DOOR_HEIGHT
	var low := Vector3(HouseLayout.KITCHEN_EAST_X, header_bottom, HouseLayout.HALL_BACK_Z)
	var high := Vector3(HouseLayout.BATH_WEST_X, HouseLayout.ceiling_y(), HouseLayout.inner_max_z())
	parts.solid_span("wallpaper", low, high)


static func _add_bath_hall_wall(parts: HouseParts) -> void:
	var door_hole := _door_hole(BATH_DOOR_FROM_X, BATH_DOOR_TO_X)
	var pieces := _wall_pieces(HouseLayout.KITCHEN_EAST_X, HouseLayout.BATH_EAST_X, door_hole)
	var bath_face := HouseLayout.BATH_FRONT_Z
	var hall_face := HouseLayout.HALL_BACK_Z
	for piece: Rect2 in pieces:
		_box_along_x(parts, "bath_wall", piece, Vector2(bath_face, bath_face + SKIN))
		_box_along_x(parts, "wallpaper", piece, Vector2(bath_face + SKIN, hall_face))
		_collide_along_x(parts, piece, Vector2(bath_face, hall_face))


static func _add_bedroom_wall(parts: HouseParts) -> void:
	var door_hole := _door_hole(BEDROOM_DOOR_FROM_Z, BEDROOM_DOOR_TO_Z)
	var pieces := _wall_pieces(HouseLayout.inner_min_z(), HouseLayout.inner_max_z(), door_hole)
	var west_face := HouseLayout.BATH_EAST_X
	var east_face := HouseLayout.BEDROOM_WEST_X
	var hall_break := PackedFloat32Array([HouseLayout.BATH_FRONT_Z])
	for piece: Rect2 in pieces:
		_box_along_z(parts, "wallpaper", piece, Vector2(west_face + SKIN, east_face - SKIN))
		_box_along_z(parts, "bedroom_wall", piece, Vector2(east_face - SKIN, east_face))
		for west_piece: Rect2 in HouseWalls.split_at(piece, hall_break):
			var west_material := "wallpaper"
			if west_piece.get_center().x < HouseLayout.BATH_FRONT_Z:
				west_material = "bath_wall"
			var west_skin := Vector2(west_face, west_face + SKIN)
			_box_along_z(parts, west_material, west_piece, west_skin)
		_collide_along_z(parts, piece, Vector2(west_face, east_face))


static func _add_door_casings(parts: HouseParts) -> void:
	var hall_opening := Vector2(HouseLayout.HALL_BACK_Z, HouseLayout.inner_max_z())
	var hall_faces := Vector2(HouseLayout.KITCHEN_EAST_X, HouseLayout.BATH_WEST_X)
	_casing_on_wall_at_x(parts, hall_opening, hall_faces)
	var bath_opening := Vector2(BATH_DOOR_FROM_X, BATH_DOOR_TO_X)
	var bath_faces := Vector2(HouseLayout.BATH_FRONT_Z, HouseLayout.HALL_BACK_Z)
	_casing_on_wall_at_z(parts, bath_opening, bath_faces)
	var bedroom_opening := Vector2(BEDROOM_DOOR_FROM_Z, BEDROOM_DOOR_TO_Z)
	var bedroom_faces := Vector2(HouseLayout.BATH_EAST_X, HouseLayout.BEDROOM_WEST_X)
	_casing_on_wall_at_x(parts, bedroom_opening, bedroom_faces)


static func _add_doors(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var bath_hinge_z := (HouseLayout.BATH_FRONT_Z + HouseLayout.HALL_BACK_Z) * 0.5
	var bath_hinge := Vector3(BATH_DOOR_TO_X - 0.01, floor_top + 0.01, bath_hinge_z)
	HouseDoorPanel.add(parts, bath_hinge, Vector3.LEFT, -88.0, DOOR_SIZE, "door_interior")
	var bedroom_hinge_x := (HouseLayout.BATH_EAST_X + HouseLayout.BEDROOM_WEST_X) * 0.5
	var bedroom_hinge := Vector3(bedroom_hinge_x, floor_top + 0.01, BEDROOM_DOOR_TO_Z - 0.01)
	HouseDoorPanel.add(parts, bedroom_hinge, Vector3.FORWARD, -88.0, DOOR_SIZE, "door_interior")


static func _casing_on_wall_at_x(parts: HouseParts, opening: Vector2, faces: Vector2) -> void:
	var along := Vector3(0.0, 0.0, 1.0)
	for face_x: float in [faces.x - CASING_DEPTH * 0.5, faces.y + CASING_DEPTH * 0.5]:
		_casing_frame(parts, Vector3(face_x, 0.0, 0.0), along, opening)


static func _casing_on_wall_at_z(parts: HouseParts, opening: Vector2, faces: Vector2) -> void:
	var along := Vector3(1.0, 0.0, 0.0)
	for face_z: float in [faces.x - CASING_DEPTH * 0.5, faces.y + CASING_DEPTH * 0.5]:
		_casing_frame(parts, Vector3(0.0, 0.0, face_z), along, opening)


static func _casing_frame(
	parts: HouseParts, face: Vector3, along: Vector3, opening: Vector2
) -> void:
	var across := Vector3.ONE - along - Vector3.UP
	var jamb_height := HouseLayout.DOOR_HEIGHT
	var jamb_size := along * CASING_WIDTH + Vector3.UP * jamb_height + across * CASING_DEPTH
	var jamb_y := HouseLayout.FLOOR_TOP + jamb_height * 0.5
	for edge: float in [opening.x - CASING_WIDTH * 0.5, opening.y + CASING_WIDTH * 0.5]:
		var jamb_center := face + along * edge + Vector3.UP * jamb_y
		parts.box("trim_wood", jamb_center, jamb_size)
	var head_length := opening.y - opening.x + CASING_WIDTH * 2.0
	var head_size := along * head_length + Vector3.UP * CASING_WIDTH + across * CASING_DEPTH
	var head_y := HouseLayout.FLOOR_TOP + jamb_height + CASING_WIDTH * 0.5
	var head_center := face + along * ((opening.x + opening.y) * 0.5) + Vector3.UP * head_y
	parts.box("trim_wood", head_center, head_size)


static func _full_height(from_along: float, to_along: float) -> Rect2:
	var length := to_along - from_along
	return Rect2(from_along, HouseLayout.FLOOR_TOP, length, HouseLayout.ROOM_HEIGHT)


static func _door_hole(from_along: float, to_along: float) -> Array[Rect2]:
	var width := to_along - from_along
	var hole := Rect2(from_along, HouseLayout.FLOOR_TOP, width, HouseLayout.DOOR_HEIGHT)
	var holes: Array[Rect2] = [hole]
	return holes


static func _wall_pieces(from_along: float, to_along: float, holes: Array[Rect2]) -> Array[Rect2]:
	var floor_top := HouseLayout.FLOOR_TOP
	var ceiling := HouseLayout.ceiling_y()
	return HouseWalls.segments(from_along, to_along, floor_top, ceiling, holes)


static func _box_along_x(
	parts: HouseParts, material_name: String, piece: Rect2, z_span: Vector2
) -> void:
	var low := Vector3(piece.position.x, piece.position.y, z_span.x)
	var high := Vector3(piece.end.x, piece.end.y, z_span.y)
	parts.span(material_name, low, high)


static func _box_along_z(
	parts: HouseParts, material_name: String, piece: Rect2, x_span: Vector2
) -> void:
	var low := Vector3(x_span.x, piece.position.y, piece.position.x)
	var high := Vector3(x_span.y, piece.end.y, piece.end.x)
	parts.span(material_name, low, high)


static func _collide_along_x(parts: HouseParts, piece: Rect2, z_span: Vector2) -> void:
	var low := Vector3(piece.position.x, piece.position.y, z_span.x)
	var high := Vector3(piece.end.x, piece.end.y, z_span.y)
	parts.collider((low + high) * 0.5, high - low)


static func _collide_along_z(parts: HouseParts, piece: Rect2, x_span: Vector2) -> void:
	var low := Vector3(x_span.x, piece.position.y, piece.position.x)
	var high := Vector3(x_span.y, piece.end.y, piece.end.x)
	parts.collider((low + high) * 0.5, high - low)
