class_name HouseBlinds
extends RefCounted

const SLAT_PITCH := 0.026
const STACK_PITCH := 0.007
const SLAT_THICKNESS := 0.0025
const SLAT_DEPTH := 0.025
const MOUNT_DEPTH := 0.03
const HEAD_GAP := 0.05
const BENT_EXTRA_TILT := 0.9
const VANE_WIDTH := 0.089
const VANE_THICKNESS := 0.003
const VANE_DEPTH := 0.09


static func add_mini_blind(
	parts: HouseParts,
	opening: HouseOpening,
	bottom_y: float,
	drop: float,
	tilt: float,
	missing: PackedInt32Array,
	bent: PackedInt32Array
) -> void:
	var depth := HouseLayout.WALL_THICKNESS + MOUNT_DEPTH
	var top_y := opening.top_y()
	var width := opening.width + 0.02
	_add_rail(parts, opening, top_y - 0.02, depth, Vector2(width + 0.02, 0.04))
	var first_slat_y := top_y - HEAD_GAP
	var open_height := first_slat_y - bottom_y
	var spread_count := int(open_height * drop / SLAT_PITCH)
	for slat_index: int in range(spread_count):
		if missing.has(slat_index):
			continue
		var slat_tilt := tilt
		if bent.has(slat_index):
			slat_tilt += BENT_EXTRA_TILT
		var slat_y := first_slat_y - float(slat_index) * SLAT_PITCH
		_add_slat(parts, opening, Vector3(width, slat_y, depth), slat_tilt)
	var stack_top := first_slat_y - float(spread_count) * SLAT_PITCH
	var stacked_count := int(open_height * (1.0 - drop) / SLAT_PITCH)
	for stack_index: int in range(stacked_count):
		var stacked_y := stack_top - float(stack_index) * STACK_PITCH
		_add_slat(parts, opening, Vector3(width, stacked_y, depth), 0.0)
	var rail_y := stack_top - float(stacked_count) * STACK_PITCH - 0.012
	_add_rail(parts, opening, rail_y, depth, Vector2(width, 0.016))
	_add_cords(parts, opening, Vector2(rail_y, top_y - 0.02), depth, width)


static func vertical_blind_pivot(opening: HouseOpening) -> Vector3:
	var depth := HouseLayout.WALL_THICKNESS + 0.09
	return HouseWalls.point_on_wall(opening.wall, opening.along_center, opening.top_y(), depth)


static func add_vertical_blinds(parts: HouseParts, opening: HouseOpening) -> void:
	var rail_length := opening.width + 0.12
	parts.box("vertical_blind", Vector3(0.0, -0.02, 0.0), Vector3(rail_length, 0.04, 0.06))
	var vane_height := opening.height - 0.06
	var half_rail := rail_length * 0.5
	for vane_index: int in range(9):
		var stacked_x := half_rail - 0.05 - float(vane_index) * 0.022
		_add_vane(parts, Vector3(stacked_x, -0.04, 0.0), vane_height, Vector3(0.0, 1.45, 0.0))
	var hanging_offsets: Array[float] = [-0.88, -0.12, 0.08, 0.3, 0.52]
	var hanging_turns: Array[Vector3] = [
		Vector3(0.0, 1.5, 0.05),
		Vector3(0.0, 0.5, -0.22),
		Vector3(0.0, 1.55, 0.0),
		Vector3(0.0, 1.0, -0.06),
		Vector3(0.0, 1.3, 0.1),
	]
	for hanging_index: int in range(hanging_offsets.size()):
		var hook := Vector3(hanging_offsets[hanging_index], -0.04, 0.0)
		_add_vane(parts, hook, vane_height, hanging_turns[hanging_index])


static func add_fallen_vane(parts: HouseParts, floor_point: Vector3) -> void:
	var vane_size := Vector3(VANE_WIDTH, VANE_THICKNESS, 1.7)
	parts.turned_box("vertical_blind", floor_point, vane_size, Vector3(0.0, 0.5, 0.04))


static func _add_vane(parts: HouseParts, hook: Vector3, vane_height: float, turn: Vector3) -> void:
	var vane_basis := Basis.from_euler(turn)
	var center := hook + vane_basis * Vector3(0.0, -vane_height * 0.5, 0.0)
	var vane_size := Vector3(VANE_WIDTH, vane_height, VANE_THICKNESS)
	parts.turned_box("vertical_blind", center, vane_size, turn)
	var weight_center := hook + vane_basis * Vector3(0.0, -vane_height + 0.01, 0.0)
	parts.turned_box("vertical_blind", weight_center, Vector3(VANE_WIDTH, 0.02, 0.008), turn)


static func _add_slat(parts: HouseParts, opening: HouseOpening, slat: Vector3, tilt: float) -> void:
	var slat_width := slat.x
	var center := HouseWalls.point_on_wall(opening.wall, opening.along_center, slat.y, slat.z)
	if HouseWalls.runs_along_x(opening.wall):
		var size_on_x := Vector3(slat_width, SLAT_THICKNESS, SLAT_DEPTH)
		parts.turned_box("blinds", center, size_on_x, Vector3(tilt, 0.0, 0.0))
		return
	var size_on_z := Vector3(SLAT_DEPTH, SLAT_THICKNESS, slat_width)
	parts.turned_box("blinds", center, size_on_z, Vector3(0.0, 0.0, tilt))


static func _add_rail(
	parts: HouseParts, opening: HouseOpening, rail_y: float, depth: float, rail: Vector2
) -> void:
	var center := HouseWalls.point_on_wall(opening.wall, opening.along_center, rail_y, depth)
	var along := HouseWalls.along_direction(opening.wall)
	var across := Vector3.ONE - along - Vector3.UP
	var size := along * rail.x + Vector3.UP * rail.y + across * 0.035
	parts.box("blinds", center, size)


static func _add_cords(
	parts: HouseParts, opening: HouseOpening, height_span: Vector2, depth: float, width: float
) -> void:
	var along := HouseWalls.along_direction(opening.wall)
	for share: float in [-0.35, 0.35]:
		var along_point := opening.along_center + share * width
		var low := HouseWalls.point_on_wall(opening.wall, along_point, height_span.x, depth)
		var high := HouseWalls.point_on_wall(opening.wall, along_point, height_span.y, depth)
		parts.rod("blinds", low, high, 0.0012)
	var wand_along := opening.along_center + width * 0.46
	var wand_top := HouseWalls.point_on_wall(opening.wall, wand_along, height_span.y, depth + 0.02)
	var wand_bottom := wand_top + Vector3.DOWN * 0.55 + along * 0.01
	parts.rod("blinds", wand_top, wand_bottom, 0.004)
