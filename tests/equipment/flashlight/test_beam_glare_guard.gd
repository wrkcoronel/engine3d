extends TestCase

const FRAME := 1.0 / 60.0


func test_far_surface_gets_the_whole_beam() -> void:
	assert_near(BeamGlareGuard.share_at(1.8), 1.0, 0.001, "longe, luz inteira")
	assert_near(BeamGlareGuard.share_at(30.0), 1.0, 0.001, "bem longe, luz inteira")


func test_near_surface_gets_a_weaker_but_visible_beam() -> void:
	var touching := BeamGlareGuard.share_at(0.1)
	var knee_high := BeamGlareGuard.share_at(0.8)
	assert_true(touching < 0.35, "colada no chao nao estoura")
	assert_true(touching > 0.2, "colada no chao ainda ilumina")
	assert_true(knee_high > touching, "clareia ao se afastar")


func test_light_adapts_without_a_jump() -> void:
	var guard := BeamGlareGuard.new()
	var last_share := guard.share
	for frame: int in 60:
		var share := guard.share_after(FRAME, 0.1)
		assert_true(absf(share - last_share) < 0.06, "a luz nao salta")
		last_share = share
	assert_near(last_share, BeamGlareGuard.DIMMEST_SHARE, 0.001, "chega ao minimo")


func test_distance_is_measured_to_the_ground_and_ignores_the_holder() -> void:
	var holder := _box_at(Vector3(0.0, 0.0, -0.6))
	_box_at(Vector3(0.0, 0.0, -1.5))
	var lamp := Node3D.new()
	spawn(lamp)
	await tree.physics_frame
	await tree.physics_frame
	var distance := BeamGlareGuard.distance_ahead(lamp, holder)
	assert_near(distance, 1.4, 0.02, "mede ate a parede, sem contar o jogador")


func _box_at(place: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 1.0, 0.2)
	shape.shape = box
	body.add_child(shape)
	body.position = place
	spawn(body)
	return body
