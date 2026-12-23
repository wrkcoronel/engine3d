extends TestCase


func test_shallow_bullet_angle_triggers_skip() -> void:
	var shallow_dir := Vector3(1.0, -0.15, 0.0).normalized()
	var steep_dir := Vector3(0.2, -0.95, 0.0).normalized()
	assert_true(WaterSplash.is_shallow_skip(shallow_dir), "angulo raso ricocheteia na agua")
	assert_true(not WaterSplash.is_shallow_skip(steep_dir), "tiro vertical afunda direto")


func test_skip_point_advances_horizontally_along_shot() -> void:
	var hit := Vector3(10.0, -0.04, 5.0)
	var dir := Vector3(1.0, -0.1, 0.0).normalized()
	var skipped := WaterSplash.skip_point(hit, dir)
	assert_near(skipped.x, 10.0 + WaterSplash.SKIP_DISTANCE, 0.01, "avanca na direcao do tiro")
	assert_near(skipped.y, hit.y, 0.001, "mantem altura da superficie")


func test_procedural_water_textures_and_sounds_are_valid() -> void:
	var droplet := WaterTextures.splash_droplet_texture()
	var foam := WaterTextures.foam_ring_texture()
	var bubble := WaterTextures.bubble_texture()
	assert_eq(droplet.get_width(), WaterTextures.DROPLET_SIZE, "textura de gota gerada")
	assert_eq(foam.get_width(), WaterTextures.FOAM_SIZE, "textura de espuma gerada")
	assert_eq(bubble.get_width(), WaterTextures.BUBBLE_SIZE, "textura de bolha gerada")
	assert_true(WaterSplash.build_splash_sound().data.size() > 0, "som de tiro na agua gerado")
	assert_true(WaterSplash.build_step_sound().data.size() > 0, "som de passo na agua gerado")
