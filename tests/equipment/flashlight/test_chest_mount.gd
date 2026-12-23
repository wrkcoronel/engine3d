extends TestCase

const FRAME := 1.0 / 60.0


func test_light_comes_from_the_chest() -> void:
	var view := Transform3D(Basis.IDENTITY, Vector3(0.0, 1.6, 0.0))
	var pose := ChestMount.new().update(FRAME, view, 0.0)
	assert_true(pose.origin.y < view.origin.y - 0.2, "sai abaixo dos olhos")


func test_light_follows_the_body_with_a_delay() -> void:
	var mount := ChestMount.new()
	mount.update(FRAME, Transform3D.IDENTITY, 0.0)
	var turned := Transform3D(Basis(Vector3.UP, 1.0), Vector3.ZERO)
	var first := mount.update(FRAME, turned, 0.0).basis.get_euler().y
	assert_true(first > 0.0 and first < 0.5, "comeca a virar atrasada")
	var last := first
	for _frame: int in 90:
		last = mount.update(FRAME, turned, 0.0).basis.get_euler().y
	assert_near(last, 1.0, 0.02, "alcanca o corpo")
