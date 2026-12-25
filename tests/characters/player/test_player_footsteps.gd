extends TestCase

const PLAYER := preload("res://contexts/characters/player/player.tscn")
const FRAMES_TO_SETTLE := 30
const WALK_SPEED := 3.2
const RUN_SPEED := 6.0
const CROUCH_SPEED := 1.7


func test_running_has_longer_and_louder_steps() -> void:
	var walking := PlayerFootsteps.stride_at(WALK_SPEED)
	var running := PlayerFootsteps.stride_at(RUN_SPEED)
	assert_true(running > walking, "correndo a passada e maior")
	assert_true(RUN_SPEED / running > WALK_SPEED / walking, "e os passos vem mais rapidos")
	var quiet := PlayerFootsteps.volume_at(CROUCH_SPEED)
	var normal := PlayerFootsteps.volume_at(WALK_SPEED)
	var loud := PlayerFootsteps.volume_at(RUN_SPEED)
	assert_true(quiet < normal and normal < loud, "agachado e baixo, correndo e alto")


func test_road_sounds_different_from_the_forest() -> void:
	assert_true(await _stands_on_hard_ground(true), "asfalto")
	cleanup()
	assert_true(not await _stands_on_hard_ground(false), "terra")


func test_body_hits_the_ground_when_thrown() -> void:
	var player := PLAYER.instantiate() as CharacterBody3D
	spawn(player)
	var sound := player.get_node("BodyFall") as BodyFallSound
	var captivity := PlayerCaptivity.new()
	sound.bind(player, captivity)
	captivity.hold(Vector3.ZERO, Vector3.FORWARD, 1.0)
	captivity.throw_away(Vector3.BACK)
	assert_true(not sound.playing, "preso e no ar ele fica calado")
	captivity.hit_the_ground()
	assert_true(sound.playing, "o corpo bate no chao")


func test_fall_rustles_in_the_forest_and_is_dry_on_the_road() -> void:
	assert_eq(await _fall_sound(false), BodyFallSound.FOREST_FALL, "no mato cai na folhagem")
	cleanup()
	assert_eq(await _fall_sound(true), BodyFallSound.ROAD_FALL, "no asfalto e pancada seca")


func _fall_sound(is_road: bool) -> AudioStream:
	var player := await _player_standing_on(is_road)
	var sound := player.get_node("BodyFall") as BodyFallSound
	var captivity := PlayerCaptivity.new()
	sound.bind(player, captivity)
	captivity.hold(Vector3.ZERO, Vector3.FORWARD, 1.0)
	captivity.throw_away(Vector3.BACK)
	captivity.hit_the_ground()
	return sound.stream


func _stands_on_hard_ground(is_road: bool) -> bool:
	return PlayerFootsteps.is_hard_ground(await _player_standing_on(is_road))


func _player_standing_on(is_road: bool) -> CharacterBody3D:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20.0, 1.0, 20.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	if is_road:
		ground.add_to_group(PlayerFootsteps.HARD_GROUND)
	spawn(ground)
	var player := PLAYER.instantiate() as CharacterBody3D
	player.position.y = 1.0
	spawn(player)
	for frame: int in FRAMES_TO_SETTLE:
		await tree.physics_frame
	return player
