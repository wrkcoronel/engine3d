extends TestCase

const AREA := Rect2(0.0, 0.0, 10.0, 10.0)


func test_strength_is_full_inside_the_forest() -> void:
	var strength := ForestDarkness.strength_at(Vector2(5.0, 5.0), AREA, 4.0)
	assert_near(strength, 1.0, 0.001, "dentro da floresta o filtro fica inteiro")


func test_strength_fades_outside_the_forest() -> void:
	var halfway := ForestDarkness.strength_at(Vector2(12.0, 5.0), AREA, 4.0)
	assert_near(halfway, 0.5, 0.001, "a 2 m da borda fica pela metade")
	var far_away := ForestDarkness.strength_at(Vector2(30.0, 30.0), AREA, 4.0)
	assert_near(far_away, 0.0, 0.001, "longe da floresta o filtro some")


func test_strength_without_fade_is_on_or_off() -> void:
	assert_near(ForestDarkness.strength_at(Vector2(1.0, 1.0), AREA, 0.0), 1.0, 0.001, "dentro")
	assert_near(ForestDarkness.strength_at(Vector2(-1.0, 1.0), AREA, 0.0), 0.0, 0.001, "fora")


func test_filter_turns_on_when_camera_enters() -> void:
	var darkness := ForestDarkness.new()
	spawn(darkness)
	darkness.setup(AREA)
	var camera := Camera3D.new()
	camera.position = Vector3(5.0, 1.6, 5.0)
	spawn(camera)
	camera.make_current()
	await tree.process_frame
	assert_true(darkness.visible, "filtro aparece com a camera dentro")
	assert_near(darkness.strength(), 1.0, 0.001, "forca inteira")
	camera.position = Vector3(100.0, 1.6, 100.0)
	await tree.process_frame
	assert_true(not darkness.visible, "filtro some com a camera longe")
