class_name MotelPool
extends RefCounted

const WALL_THICKNESS := 0.12
const FLOOR_THICKNESS := 0.15
const STEP_COUNT := 4
const STEP_WIDTH := 1.4
const STEP_DEPTH := 0.34
const STEPS_RAMP_THICKNESS := 0.3
const POOL_LIP_TOP_Y := 0.03


static func build_basin() -> Array[MotelPiece]:
	var pieces: Array[MotelPiece] = []
	var min_x := MotelConstants.POOL_MIN_X
	var max_x := MotelConstants.POOL_MAX_X
	var min_z := MotelConstants.POOL_MIN_Z
	var max_z := MotelConstants.POOL_MAX_Z
	var inner_min_x := min_x + PoolWaterVolume.POOL_MARGIN
	var inner_max_x := max_x - PoolWaterVolume.POOL_MARGIN
	var inner_min_z := min_z + PoolWaterVolume.POOL_MARGIN
	var inner_max_z := max_z - PoolWaterVolume.POOL_MARGIN
	var floor_y := PoolWaterVolume.BASIN_FLOOR_Y

	_add_deck_frame(
		pieces, min_x, max_x, min_z, max_z, inner_min_x, inner_max_x, inner_min_z, inner_max_z
	)
	_add_basin_walls(pieces, inner_min_x, inner_max_x, inner_min_z, inner_max_z, floor_y)
	_add_steps(pieces, inner_min_x, inner_min_z, floor_y)
	_add_coping(pieces, min_x, max_x, min_z, max_z)
	return pieces


static func _add_deck_frame(
	pieces: Array[MotelPiece],
	min_x: float,
	max_x: float,
	min_z: float,
	max_z: float,
	inner_min_x: float,
	inner_max_x: float,
	inner_min_z: float,
	inner_max_z: float
) -> void:
	pieces.append(
		MotelPiece.from_bounds(
			Vector3(min_x, 0.0, min_z), Vector3(max_x, 0.03, inner_min_z), "concrete", false
		)
	)
	pieces.append(
		MotelPiece.from_bounds(
			Vector3(min_x, 0.0, inner_max_z), Vector3(max_x, 0.03, max_z), "concrete", false
		)
	)
	pieces.append(
		MotelPiece.from_bounds(
			Vector3(min_x, 0.0, inner_min_z),
			Vector3(inner_min_x, 0.03, inner_max_z),
			"concrete",
			false
		)
	)
	pieces.append(
		MotelPiece.from_bounds(
			Vector3(inner_max_x, 0.0, inner_min_z),
			Vector3(max_x, 0.03, inner_max_z),
			"concrete",
			false
		)
	)


static func _add_basin_walls(
	pieces: Array[MotelPiece],
	inner_min_x: float,
	inner_max_x: float,
	inner_min_z: float,
	inner_max_z: float,
	floor_y: float
) -> void:
	pieces.append(
		MotelPiece.from_bounds(
			Vector3(
				inner_min_x - WALL_THICKNESS,
				floor_y - FLOOR_THICKNESS,
				inner_min_z - WALL_THICKNESS
			),
			Vector3(inner_max_x + WALL_THICKNESS, floor_y, inner_max_z + WALL_THICKNESS),
			"pool_tile",
			true
		)
	)
	pieces.append(
		MotelPiece.from_bounds(
			Vector3(inner_min_x - WALL_THICKNESS, floor_y, inner_min_z - WALL_THICKNESS),
			Vector3(inner_max_x + WALL_THICKNESS, 0.03, inner_min_z),
			"pool_tile",
			true
		)
	)
	pieces.append(
		MotelPiece.from_bounds(
			Vector3(inner_min_x - WALL_THICKNESS, floor_y, inner_max_z),
			Vector3(inner_max_x + WALL_THICKNESS, 0.03, inner_max_z + WALL_THICKNESS),
			"pool_tile",
			true
		)
	)
	pieces.append(
		MotelPiece.from_bounds(
			Vector3(inner_min_x - WALL_THICKNESS, floor_y, inner_min_z),
			Vector3(inner_min_x, 0.03, inner_max_z),
			"pool_tile",
			true
		)
	)
	pieces.append(
		MotelPiece.from_bounds(
			Vector3(inner_max_x, floor_y, inner_min_z),
			Vector3(inner_max_x + WALL_THICKNESS, 0.03, inner_max_z),
			"pool_tile",
			true
		)
	)


static func _add_steps(
	pieces: Array[MotelPiece], inner_min_x: float, inner_min_z: float, floor_y: float
) -> void:
	var total_depth := -floor_y
	var step_rise := total_depth / float(STEP_COUNT + 1)
	for step_index: int in range(STEP_COUNT):
		var step_min_z := inner_min_z + float(step_index) * STEP_DEPTH
		var step_max_z := step_min_z + STEP_DEPTH
		var step_top := -float(step_index + 1) * step_rise
		pieces.append(
			MotelPiece.from_bounds(
				Vector3(inner_min_x, floor_y, step_min_z),
				Vector3(inner_min_x + STEP_WIDTH, step_top, step_max_z),
				"pool_tile",
				false
			)
		)


static func steps_ramp_collision() -> CollisionShape3D:
	var inner_min_x := MotelConstants.POOL_MIN_X + PoolWaterVolume.POOL_MARGIN
	var inner_min_z := MotelConstants.POOL_MIN_Z + PoolWaterVolume.POOL_MARGIN
	var ramp_middle_x := inner_min_x + STEP_WIDTH * 0.5
	var last_step_middle := (float(STEP_COUNT) + 0.5) * STEP_DEPTH
	var ramp_end_z := inner_min_z + last_step_middle
	var ramp_start := Vector3(ramp_middle_x, POOL_LIP_TOP_Y, inner_min_z)
	var ramp_end := Vector3(ramp_middle_x, PoolWaterVolume.BASIN_FLOOR_Y, ramp_end_z)
	var along_ramp := ramp_end - ramp_start
	var tilt := atan2(-along_ramp.y, along_ramp.z)
	var ramp_basis := Basis(Vector3.RIGHT, tilt)
	var top_middle := ramp_start.lerp(ramp_end, 0.5)
	var half_thickness := STEPS_RAMP_THICKNESS * 0.5
	var ramp_center := top_middle - ramp_basis.y * half_thickness
	var shape := BoxShape3D.new()
	shape.size = Vector3(STEP_WIDTH, STEPS_RAMP_THICKNESS, along_ramp.length())
	var collision := CollisionShape3D.new()
	collision.name = "PoolStepsRamp"
	collision.shape = shape
	collision.transform = Transform3D(ramp_basis, ramp_center)
	return collision


static func _add_coping(
	pieces: Array[MotelPiece], min_x: float, max_x: float, min_z: float, max_z: float
) -> void:
	pieces.append(
		MotelPiece.from_bounds(
			Vector3(min_x + 1.15, 0.03, min_z + 1.15),
			Vector3(max_x - 1.15, 0.06, min_z + 1.35),
			"paint_white",
			false
		)
	)
	pieces.append(
		MotelPiece.from_bounds(
			Vector3(min_x + 1.15, 0.03, max_z - 1.35),
			Vector3(max_x - 1.15, 0.06, max_z - 1.15),
			"paint_white",
			false
		)
	)
	pieces.append(
		MotelPiece.from_bounds(
			Vector3(min_x + 1.15, 0.03, min_z + 1.35),
			Vector3(min_x + 1.35, 0.06, max_z - 1.35),
			"paint_white",
			false
		)
	)
	pieces.append(
		MotelPiece.from_bounds(
			Vector3(max_x - 1.35, 0.03, min_z + 1.35),
			Vector3(max_x - 1.15, 0.06, max_z - 1.35),
			"paint_white",
			false
		)
	)
