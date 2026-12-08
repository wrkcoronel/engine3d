extends TestCase


func _ramp_height_at(collision: CollisionShape3D, z_position: float) -> float:
	var shape := collision.shape as BoxShape3D
	var up_side := collision.transform.basis.y
	var half_thickness := shape.size.y * 0.5
	var point_on_top := collision.transform.origin + up_side * half_thickness
	var forward_distance := z_position - point_on_top.z
	var height_change := up_side.z * forward_distance / up_side.y
	return point_on_top.y - height_change


func test_ramp_starts_at_the_pool_lip() -> void:
	var collision := MotelPool.steps_ramp_collision()
	var inner_min_z := MotelConstants.POOL_MIN_Z + PoolWaterVolume.POOL_MARGIN
	var ramp_height := _ramp_height_at(collision, inner_min_z)
	assert_near(ramp_height, MotelPool.POOL_LIP_TOP_Y, 0.01, "comeca na borda")
	collision.free()


func test_ramp_stays_close_to_each_step() -> void:
	var collision := MotelPool.steps_ramp_collision()
	var inner_min_z := MotelConstants.POOL_MIN_Z + PoolWaterVolume.POOL_MARGIN
	var step_rise := -PoolWaterVolume.BASIN_FLOOR_Y / float(MotelPool.STEP_COUNT + 1)
	for step_index: int in MotelPool.STEP_COUNT:
		var step_middle_z := inner_min_z + (float(step_index) + 0.5) * MotelPool.STEP_DEPTH
		var step_top := -float(step_index + 1) * step_rise
		var ramp_height := _ramp_height_at(collision, step_middle_z)
		assert_near(ramp_height, step_top, step_rise, "rampa perto do degrau %d" % step_index)
	collision.free()


func test_ramp_ends_on_the_pool_floor() -> void:
	var collision := MotelPool.steps_ramp_collision()
	var shape := collision.shape as BoxShape3D
	var half_length := shape.size.z * 0.5
	var up_side := collision.transform.basis.y
	var forward := collision.transform.basis.z
	var top_middle := collision.transform.origin + up_side * shape.size.y * 0.5
	var ramp_end := top_middle + forward * half_length
	assert_near(ramp_end.y, PoolWaterVolume.BASIN_FLOOR_Y, 0.01, "termina no fundo")
	var slope_degrees := rad_to_deg(up_side.angle_to(Vector3.UP))
	assert_true(slope_degrees < 45.0, "da para andar sem escorregar")
	collision.free()


func test_steps_are_only_visual() -> void:
	var solid_steps := 0
	for piece: MotelPiece in MotelPool.build_basin():
		var is_step := piece.material_name == "pool_tile" and piece.size.x == MotelPool.STEP_WIDTH
		if is_step and piece.solid:
			solid_steps += 1
	assert_eq(solid_steps, 0, "os degraus nao travam o jogador")
