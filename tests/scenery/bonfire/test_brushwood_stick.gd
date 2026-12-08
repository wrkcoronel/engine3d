extends TestCase


func test_stick_measures_itself() -> void:
	var stick := BrushwoodStick.create(Vector3.ZERO, Vector3(0.0, 2.0, 0.0), 0.04, 0.02, 0.5, 5)
	var direction := stick.direction()
	var middle := stick.point_at(0.5)
	assert_near(stick.length(), 2.0, 0.001, "comprimento do galho")
	assert_true(direction.is_equal_approx(Vector3.UP), "aponta para cima")
	assert_true(middle.is_equal_approx(Vector3(0.0, 1.0, 0.0)), "meio do galho")
	assert_near(stick.highest_point(), 2.0, 0.001, "ponta mais alta")


func test_heat_is_kept_between_cold_and_burning() -> void:
	var too_hot := BrushwoodStick.create(Vector3.ZERO, Vector3.RIGHT, 0.03, 0.01, 3.0, 5)
	var too_cold := BrushwoodStick.create(Vector3.ZERO, Vector3.RIGHT, 0.03, 0.01, -1.0, 5)
	assert_near(too_hot.heat, 1.0, 0.001, "calor maximo e 1")
	assert_near(too_cold.heat, 0.0, 0.001, "calor minimo e 0")
