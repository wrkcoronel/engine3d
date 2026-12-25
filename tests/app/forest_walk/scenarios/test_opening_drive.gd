extends TestCase

const FOREST_SCENE := "res://app/forest_walk/forest_walk.tscn"
const FRAMES_PER_SECOND := 60
const LONGEST_DRIVE_SECONDS := 60
const FRAMES_AFTER_THE_SCENE := 240
const MOUSE_JUMP := Vector2(901.0, -169.0)


func test_car_drives_itself_and_the_player_wakes_up_at_night_without_any_key() -> void:
	var game := (load(FOREST_SCENE) as PackedScene).instantiate() as Node3D
	spawn(game)
	var opening := game.get_node("Opening") as OpeningDrive
	var player := game.get_node("Player") as CharacterBody3D
	var entity := game.get_node("Entity") as SpectralEntity
	game.call("play_opening")
	assert_true(not player.visible, "o jogador esta sentado no carro")
	assert_true(not entity.is_entity_enabled(), "o Hunter nao aparece na viagem")
	await _watch_until_it_breaks(opening)
	assert_eq(opening.stage, OpeningDrive.Stage.BROKEN_DOWN, "o carro morre no acostamento")
	_check_car_is_beside_the_road(game, opening.car())
	await opening.car().driver_watched_engine
	assert_true(not player.visible, "olha a fumaca antes de escurecer")
	await opening.left_the_car
	await tree.process_frame
	assert_true(player.visible, "o jogador esta em pe")
	assert_true(entity.is_entity_enabled(), "o Hunter volta a existir")
	assert_true(opening.car().driver_has_control, "depois da cena o carro obedece ao jogador")
	assert_true(opening.car().input.from_keyboard, "e volta a ouvir o teclado")
	var distance := player.global_position.distance_to(opening.car().global_position)
	assert_true(distance < 4.0, "ele acorda ao lado do carro")


func test_skipping_the_drive_leaves_the_player_beside_the_parked_car() -> void:
	var game := (load(FOREST_SCENE) as PackedScene).instantiate() as Node3D
	spawn(game)
	var opening := game.get_node("Opening") as OpeningDrive
	var player := game.get_node("Player") as CharacterBody3D
	game.call("play_opening")
	await tree.physics_frame
	opening.skip()
	await opening.left_the_car
	await tree.process_frame
	_check_car_is_beside_the_road(game, opening.car())
	var distance := player.global_position.distance_to(opening.car().global_position)
	assert_true(distance < 4.0, "pular tambem deixa o jogador ao lado do carro")


func test_skipping_while_he_steps_out_ends_the_scene_only_once() -> void:
	var game := (load(FOREST_SCENE) as PackedScene).instantiate() as Node3D
	spawn(game)
	var opening := game.get_node("Opening") as OpeningDrive
	game.call("play_opening")
	var endings: Array[bool] = []
	opening.left_the_car.connect(func() -> void: endings.append(true))
	await _watch_until_it_breaks(opening)
	await opening.car().door_opened
	opening.skip()
	opening.skip()
	await opening.left_the_car
	for frame: int in FRAMES_AFTER_THE_SCENE:
		await tree.physics_frame
	assert_eq(endings.size(), 1, "a cena termina uma vez so")
	assert_true(not opening.car().has_driver(), "ele esta fora do carro")
	assert_true(not opening.car().is_stepping_out(), "a animacao de sair parou")


func test_mouse_and_keys_do_nothing_during_the_scene() -> void:
	var game := (load(FOREST_SCENE) as PackedScene).instantiate() as Node3D
	spawn(game)
	var opening := game.get_node("Opening") as OpeningDrive
	game.call("play_opening")
	var car := opening.car()
	var camera := car.get_node("Camera") as OldCarCamera
	var pitch_before := camera.rotation.x
	var yaw_before := camera.rotation.y
	var motion := InputEventMouseMotion.new()
	motion.relative = MOUSE_JUMP
	car._unhandled_input(motion)
	assert_near(camera.rotation.x, pitch_before, 0.001, "o mouse nao vira a cabeca")
	assert_near(camera.rotation.y, yaw_before, 0.001, "nem para o lado")
	var door_key := InputEventKey.new()
	door_key.keycode = KEY_E
	door_key.pressed = true
	car._unhandled_input(door_key)
	assert_true(not car.is_stepping_out(), "E nao interrompe a cena")
	await tree.physics_frame


func _watch_until_it_breaks(opening: OpeningDrive) -> void:
	for frame: int in LONGEST_DRIVE_SECONDS * FRAMES_PER_SECOND:
		if opening.stage != OpeningDrive.Stage.DRIVING:
			print("        dirigiu por %.1f s" % (float(frame) / FRAMES_PER_SECOND))
			return
		await tree.physics_frame


func _check_car_is_beside_the_road(game: Node3D, car: OldCar) -> void:
	var forest := game.get_node("SunlitForest") as SunlitForest
	var place := Vector2(car.global_position.x, car.global_position.z)
	var road := forest.road().path
	assert_true(road.distance_to(place) > EngineTrouble.OFF_THE_ROAD, "fora da pista")
	var road_direction := road.direction_at(road.distance_along_at(place))
	var car_forward := -car.global_basis.z
	var parallel := road_direction.dot(Vector2(car_forward.x, car_forward.z).normalized())
	assert_true(parallel > 0.95, "de lado com a pista, pronto para voltar")
	assert_true(car.global_basis.y.y > 0.9, "sem capotar")
