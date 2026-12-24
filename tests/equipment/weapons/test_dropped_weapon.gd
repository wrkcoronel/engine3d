extends TestCase

const GUN_SCENE := "res://contexts/equipment/weapons/gun.tscn"
const RIFLE_INDEX := 3
const LANDING := Vector3(2.0, 0.0, -3.0)


func _spawn_floor() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	shape.position = Vector3.DOWN * 0.5
	ground.add_child(shape)
	spawn(ground)


func _model(weapon_index: int) -> Node3D:
	var gun := (load(GUN_SCENE) as PackedScene).instantiate()
	var model := gun.get_node(WeaponCatalog.all()[weapon_index].model_name) as Node3D
	gun.remove_child(model)
	model.owner = null
	gun.free()
	spawn(model)
	return model


func _launch(weapon_index: int) -> DroppedWeapon:
	var weapon := DroppedWeapon.from_model(_model(weapon_index), weapon_index)
	spawn(weapon)
	var hand := Transform3D(Basis.IDENTITY, Vector3(0.0, 2.0, 0.0))
	var velocity := DropLanding.launch_velocity(hand.origin, LANDING, 9.8)
	weapon.launch(hand, LANDING, velocity, Vector3(3.0, 4.0, 2.0))
	return weapon


func _wait_until_resting(weapon: DroppedWeapon) -> void:
	for frame: int in 400:
		if weapon.is_resting():
			break
		await tree.physics_frame
	await tree.create_timer(DroppedWeapon.LAY_DOWN_SECONDS + 0.1).timeout


func test_every_weapon_stops_lying_on_its_side() -> void:
	_spawn_floor()
	for weapon_index: int in WeaponCatalog.all().size():
		var weapon := _launch(weapon_index)
		await _wait_until_resting(weapon)
		var side_height := absf(weapon.global_basis.x.y)
		assert_true(weapon.is_resting(), "arma %d para de rolar" % weapon_index)
		assert_true(side_height > 0.95, "arma %d fica deitada de lado" % weapon_index)
		assert_near(weapon.global_position.y, 0.0, 0.1, "arma %d encosta no chao" % weapon_index)
		var from_landing := weapon.global_position.distance_to(LANDING)
		assert_true(from_landing < 2.5, "arma %d para perto do ponto escolhido" % weapon_index)


func test_weapon_that_falls_out_of_the_world_comes_back() -> void:
	_spawn_floor()
	var weapon := _launch(0)
	weapon.global_position = Vector3(0.0, -30.0, 0.0)
	await _wait_until_resting(weapon)
	var from_landing := weapon.global_position.distance_to(LANDING)
	assert_true(from_landing < 0.2, "volta para o ponto perto do jogador")


func test_copy_has_no_scope_camera_flash_or_sound() -> void:
	var weapon := _launch(RIFLE_INDEX)
	assert_eq(weapon.find_children("*", "Camera3D", true, false).size(), 0, "sem camera")
	assert_eq(weapon.find_children("*", "SubViewport", true, false).size(), 0, "sem imagem")
	assert_eq(weapon.find_children("*", "AudioStreamPlayer", true, false).size(), 0, "sem som")
	var flashes := 0
	for node: Node in weapon.find_children("*", "", true, false):
		if node is MuzzleFlashVisual:
			flashes += 1
	assert_eq(flashes, 0, "sem clarao de tiro")


func test_copy_is_seen_by_the_world_and_keeps_its_size() -> void:
	var weapon := _launch(RIFLE_INDEX)
	var parts := weapon.find_children("*", "MeshInstance3D", true, false)
	assert_true(parts.size() > 5, "a arma tem as pecas do modelo")
	assert_true(weapon.size().z > 0.9, "o rifle no chao tem o comprimento do rifle")
	assert_true(weapon.size().z < 1.4, "o rifle no chao nao cresceu")
	for node: Node in weapon.find_children("*", "GeometryInstance3D", true, false):
		var part := node as GeometryInstance3D
		assert_true(part.layers != ChestGlow.HELD_ITEM_LAYER, "peca fora da camada da mao")


func test_no_light_text_or_particles_point_to_the_weapon() -> void:
	var weapon := _launch(0)
	for hint: String in ["Light3D", "CanvasLayer", "Label", "Label3D", "GPUParticles3D"]:
		var hints := weapon.find_children("*", hint, true, false)
		assert_eq(hints.size(), 0, "arma no chao sem %s" % hint)


func test_whole_weapon_glows_only_for_a_player_who_is_near() -> void:
	var weapon := _launch(0)
	for node: Node in weapon.find_children("*", "GeometryInstance3D", true, false):
		var part := node as GeometryInstance3D
		assert_eq(part.material_overlay, DroppedWeaponModel.GLOW, "peca com o brilho")
	var gone_beyond := _glow_setting(&"gone_beyond")
	assert_true(_glow_setting(&"whole_within") > GunDrop.PICK_UP_DISTANCE, "aceso ao alcance")
	assert_true(gone_beyond < DropLanding.FARTHEST_DISTANCE, "de longe fica apagada")


func test_weapon_in_hand_does_not_glow() -> void:
	var model := _model(0)
	var weapon := DroppedWeapon.from_model(model, 0)
	spawn(weapon)
	for node: Node in model.find_children("*", "GeometryInstance3D", true, false):
		var part := node as GeometryInstance3D
		assert_true(part.material_overlay != DroppedWeaponModel.GLOW, "a da mao fica normal")


func _glow_setting(setting: StringName) -> float:
	return DroppedWeaponModel.GLOW.get_shader_parameter(setting)


func test_flashlight_beam_can_light_the_weapon() -> void:
	var weapon := _launch(0)
	var flashlight := Flashlight.new()
	flashlight.beam_style = Flashlight.BeamStyle.CHEAP
	flashlight.mount = Flashlight.Mount.CHEST
	spawn(flashlight)
	for node: Node in weapon.find_children("*", "GeometryInstance3D", true, false):
		var part := node as GeometryInstance3D
		var is_lit := part.layers & flashlight.beam().light_cull_mask != 0
		assert_true(is_lit, "a lanterna ilumina a arma")


func test_nothing_can_bump_into_the_dropped_weapon() -> void:
	var weapon := _launch(0)
	assert_eq(weapon.collision_layer, 0, "jogador e monstro passam pela arma")


func test_lying_basis_follows_the_slope() -> void:
	var normal := Vector3(0.3, 1.0, 0.0).normalized()
	var along := Vector3(-1.0, 0.3, 0.0)
	var lying := WeaponRestingPlace.lying_basis(Basis.IDENTITY, along, normal)
	assert_near(absf(lying.x.dot(normal)), 1.0, 0.01, "o lado da arma encosta na ladeira")
	assert_near(lying.determinant(), 1.0, 0.01, "a arma nao fica espelhada")
