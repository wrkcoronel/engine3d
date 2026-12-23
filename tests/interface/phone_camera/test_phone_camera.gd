extends TestCase

const FRAME := 1.0 / 60.0


func test_still_camera_has_no_blur() -> void:
	var blur := PhoneCamera.blur_between(Basis.IDENTITY, Basis.IDENTITY, FRAME, 65.0, 1.77)
	assert_near(blur.length(), 0.0, 0.0001, "parada nao borra")


func test_turning_sideways_blurs_sideways() -> void:
	var turned := Basis(Vector3.UP, 0.05)
	var blur := PhoneCamera.blur_between(Basis.IDENTITY, turned, FRAME, 65.0, 1.77)
	assert_true(absf(blur.x) > 0.005, "borra na horizontal")
	assert_near(blur.y, 0.0, 0.0001, "nao borra na vertical")


func test_blur_has_a_limit() -> void:
	var turned := Basis(Vector3.UP, 1.5)
	var blur := PhoneCamera.blur_between(Basis.IDENTITY, turned, FRAME, 65.0, 1.77)
	assert_true(blur.length() <= PhoneCamera.LONGEST_BLUR + 0.0001, "giro brusco tem limite")
