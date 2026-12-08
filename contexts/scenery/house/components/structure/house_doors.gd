class_name HouseDoors
extends RefCounted

const JAMB := 0.035
const FRONT_DOOR_SIZE := Vector3(0.93, 1.96, 0.045)
const SCREEN_DOOR_SIZE := Vector3(0.9, 1.94, 0.025)
const SLIDER_PANEL_WIDTH := 0.93
const SLIDER_FRAME := 0.05


static func build(parts: HouseParts) -> void:
	var front := HouseLayout.opening("front_door")
	HouseWindows.line_opening(parts, front, JAMB, "trim_white")
	_add_threshold(parts, front)
	_add_front_door(parts, front)
	_add_screen_door(parts, front)
	var slider := HouseLayout.opening("back_slider")
	HouseWindows.line_opening(parts, slider, JAMB, "trim_aluminum")
	_add_threshold(parts, slider)
	_add_sliding_door(parts, slider)
	_add_mats(parts, front)


static func _add_threshold(parts: HouseParts, opening: HouseOpening) -> void:
	var piece := Rect2(opening.along_min(), HouseLayout.FLOOR_TOP - 0.02, opening.width, 0.03)
	var threshold := HouseWalls.wall_box(opening.wall, piece, -0.02, HouseLayout.WALL_THICKNESS)
	parts.span("trim_aluminum", threshold.position, threshold.end)


static func _add_front_door(parts: HouseParts, opening: HouseOpening) -> void:
	var hinge_along := opening.along_max() - JAMB
	var hinge_height := HouseLayout.FLOOR_TOP + 0.01
	var hinge := HouseWalls.point_on_wall(opening.wall, hinge_along, hinge_height, 0.09)
	var closed_direction := -HouseWalls.along_direction(opening.wall)
	var door_frame := HouseDoorPanel.add(
		parts, hinge, closed_direction, -95.0, FRONT_DOOR_SIZE, "door_exterior"
	)
	var turn := door_frame.basis.get_euler()
	var window_offset := FRONT_DOOR_SIZE.z * 0.5 + 0.003
	for face: float in [-1.0, 1.0]:
		var window_point := door_frame * Vector3(0.0, 0.55, face * window_offset)
		parts.turned_box("screen_dark", window_point, Vector3(0.34, 0.3, 0.004), turn)
		var bolt_point := door_frame * Vector3(0.395, 0.2, face * (window_offset + 0.008))
		parts.turned_box("brass", bolt_point, Vector3(0.05, 0.05, 0.016), turn)


static func _add_screen_door(parts: HouseParts, opening: HouseOpening) -> void:
	var hinge_along := opening.along_max() - JAMB
	var hinge_height := HouseLayout.FLOOR_TOP - 0.02
	var hinge := HouseWalls.point_on_wall(opening.wall, hinge_along, hinge_height, -0.03)
	var closed_direction := -HouseWalls.along_direction(opening.wall)
	var closed_yaw := atan2(-closed_direction.z, closed_direction.x)
	var yaw := closed_yaw + deg_to_rad(115.0)
	var door_basis := Basis(Vector3.UP, yaw)
	var half_size := SCREEN_DOOR_SIZE * 0.5
	var center := hinge + door_basis.x * half_size.x + Vector3.UP * half_size.y
	var door_frame := Transform3D(door_basis, center)
	var turn := Vector3(0.0, yaw, 0.0)
	var depth := SCREEN_DOOR_SIZE.z
	var frame_pieces: Array[AABB] = [
		AABB(Vector3(-half_size.x, -half_size.y, 0.0), Vector3(0.05, SCREEN_DOOR_SIZE.y, depth)),
		AABB(
			Vector3(half_size.x - 0.05, -half_size.y, 0.0), Vector3(0.05, SCREEN_DOOR_SIZE.y, depth)
		),
		AABB(
			Vector3(-half_size.x, half_size.y - 0.05, 0.0), Vector3(SCREEN_DOOR_SIZE.x, 0.05, depth)
		),
		AABB(Vector3(-half_size.x, -half_size.y, 0.0), Vector3(SCREEN_DOOR_SIZE.x, 0.1, depth)),
		AABB(Vector3(-half_size.x, -0.15, 0.0), Vector3(SCREEN_DOOR_SIZE.x, 0.08, depth)),
	]
	for piece: AABB in frame_pieces:
		parts.turned_box("trim_aluminum", door_frame * piece.get_center(), piece.size, turn)
	var screen_center := door_frame * Vector3(0.0, 0.42, 0.0)
	parts.turned_box("screen_mesh", screen_center, Vector3(0.8, 0.98, 0.003), turn)
	var torn_center := door_frame * Vector3(-0.18, -0.4, 0.01)
	var torn_turn := turn + Vector3(0.35, 0.0, 0.2)
	parts.turned_box("screen_mesh", torn_center, Vector3(0.34, 0.42, 0.003), torn_turn)
	var handle_low := door_frame * Vector3(half_size.x - 0.1, -0.05, 0.05)
	var handle_high := door_frame * Vector3(half_size.x - 0.1, 0.12, 0.05)
	parts.rod("chrome", handle_low, handle_high, 0.01)


static func _add_sliding_door(parts: HouseParts, opening: HouseOpening) -> void:
	var fixed_center := opening.along_max() - JAMB - SLIDER_PANEL_WIDTH * 0.5
	var sliding_center := fixed_center + 0.02
	_slider_panel(parts, opening, fixed_center, 0.03)
	_slider_panel(parts, opening, sliding_center, 0.085)
	var handle_along := sliding_center - SLIDER_PANEL_WIDTH * 0.5 + 0.06
	var handle_low_y := HouseLayout.FLOOR_TOP + 0.85
	var handle_low := HouseWalls.point_on_wall(opening.wall, handle_along, handle_low_y, 0.115)
	parts.rod("black_plastic", handle_low, handle_low + Vector3.UP * 0.28, 0.012)
	var bar_y := HouseLayout.FLOOR_TOP + 0.02
	var bar_start := HouseWalls.point_on_wall(opening.wall, opening.along_min() + 0.1, bar_y, 0.2)
	var bar_end := bar_start + Vector3(0.62, 0.0, 0.38)
	parts.rod("wood_post", bar_start, bar_end, 0.018)
	var vane_spot := Vector3(opening.along_center + 0.35, HouseLayout.FLOOR_TOP + 0.006, -1.55)
	HouseBlinds.add_fallen_vane(parts, vane_spot)


static func _slider_panel(
	parts: HouseParts, opening: HouseOpening, center_along: float, depth: float
) -> void:
	var bottom := HouseLayout.FLOOR_TOP + 0.02
	var top := opening.top_y() - JAMB
	var half_width := SLIDER_PANEL_WIDTH * 0.5
	var panel := Rect2(center_along - half_width, bottom, SLIDER_PANEL_WIDTH, top - bottom)
	var panel_box := HouseWalls.wall_box(opening.wall, panel, depth, depth + 0.035)
	parts.collider(panel_box.get_center(), panel_box.size)
	var frame_pieces: Array[Rect2] = [
		Rect2(panel.position.x, bottom, SLIDER_FRAME, panel.size.y),
		Rect2(panel.end.x - SLIDER_FRAME, bottom, SLIDER_FRAME, panel.size.y),
		Rect2(panel.position.x, bottom, panel.size.x, SLIDER_FRAME + 0.04),
		Rect2(panel.position.x, top - SLIDER_FRAME, panel.size.x, SLIDER_FRAME),
	]
	for piece: Rect2 in frame_pieces:
		var frame_box := HouseWalls.wall_box(opening.wall, piece, depth, depth + 0.035)
		parts.span("trim_aluminum", frame_box.position, frame_box.end)
	var glass := panel.grow(-SLIDER_FRAME)
	var glass_box := HouseWalls.wall_box(opening.wall, glass, depth + 0.015, depth + 0.02)
	parts.span("glass_window", glass_box.position, glass_box.end)


static func _add_mats(parts: HouseParts, front: HouseOpening) -> void:
	var inside := Vector3(front.along_center, HouseLayout.FLOOR_TOP + 0.008, 1.7)
	parts.box("rug", inside, Vector3(0.78, 0.01, 0.48))
	var outside := Vector3(front.along_center, 0.628, 2.62)
	parts.box("bath_mat", outside, Vector3(0.7, 0.012, 0.42))
