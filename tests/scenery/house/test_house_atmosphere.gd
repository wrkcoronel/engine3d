extends TestCase

const BOX := AABB(Vector3(0.0, 0.0, 0.0), Vector3(10.0, 2.0, 4.0))


func test_strength_is_full_inside_the_house() -> void:
	var strength := HouseAtmosphere.strength_inside(Vector3(5.0, 1.0, 2.0), BOX, 0.4)
	assert_near(strength, 1.0, 0.001, "dentro da casa o filtro fica inteiro")


func test_strength_fades_at_the_doorway() -> void:
	var strength := HouseAtmosphere.strength_inside(Vector3(5.0, 1.0, 0.2), BOX, 0.4)
	assert_near(strength, 0.5, 0.001, "na porta fica pela metade")


func test_strength_is_off_outside_or_above() -> void:
	var outside := HouseAtmosphere.strength_inside(Vector3(5.0, 1.0, -1.0), BOX, 0.4)
	assert_near(outside, 0.0, 0.001, "fora da casa nao tem filtro")
	var on_roof := HouseAtmosphere.strength_inside(Vector3(5.0, 3.0, 2.0), BOX, 0.4)
	assert_near(on_roof, 0.0, 0.001, "em cima do telhado nao tem filtro")


func test_filter_follows_the_camera() -> void:
	var atmosphere := HouseAtmosphere.new()
	spawn(atmosphere)
	atmosphere.setup(BOX, Transform3D(Basis.IDENTITY, Vector3(100.0, 0.0, 0.0)))
	var camera := Camera3D.new()
	camera.position = Vector3(105.0, 1.0, 2.0)
	spawn(camera)
	camera.make_current()
	await tree.process_frame
	assert_true(atmosphere.visible, "filtro aparece com a camera dentro")
	assert_near(atmosphere.strength(), 1.0, 0.001, "forca inteira")
	camera.position = Vector3(5.0, 1.0, 2.0)
	await tree.process_frame
	assert_true(not atmosphere.visible, "a casa saiu do lugar, entao o filtro some")


func test_yard_filter_is_full_near_the_house() -> void:
	var strength := HouseAtmosphere.strength_around(Vector3(5.0, 1.0, -3.0), BOX, 16.0, 6.0)
	assert_near(strength, 1.0, 0.001, "no quintal perto da casa o filtro fica inteiro")


func test_yard_filter_fades_far_from_the_house() -> void:
	var halfway := HouseAtmosphere.strength_around(Vector3(5.0, 1.0, -13.0), BOX, 16.0, 6.0)
	assert_near(halfway, 0.5, 0.001, "longe da casa o filtro cai pela metade")
	var far_away := HouseAtmosphere.strength_around(Vector3(5.0, 1.0, -30.0), BOX, 16.0, 6.0)
	assert_near(far_away, 0.0, 0.001, "bem longe nao tem filtro")
