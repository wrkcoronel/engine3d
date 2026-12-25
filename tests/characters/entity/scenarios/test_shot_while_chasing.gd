extends TestCase

const FOREST_SCENE := "res://app/forest_walk/forest_walk.tscn"
const PLACE_ON_TRAIL := 337.5
const LONGEST_WAIT := 1200
const FRAMES_TO_GAIN_SPEED := 60
const FRAMES_UNDER_FIRE := 90
const FRAMES_BETWEEN_SHOTS := 12
const WEAK_SHOT := 1.0
const KEPT_SHARE := 0.95


func test_he_keeps_coming_while_he_is_shot() -> void:
	var calm := await _distance_run(false)
	var under_fire := await _distance_run(true)
	print("        correu %.1f m sem tiro e %.1f m levando tiro" % [calm, under_fire])
	assert_true(calm > 2.0, "ele esta correndo")
	assert_true(under_fire >= calm * KEPT_SHARE, "os tiros nao freiam a corrida")


func _distance_run(is_shot: bool) -> float:
	cleanup()
	var game := (load(FOREST_SCENE) as PackedScene).instantiate()
	var entity := game.get_node("Entity") as SpectralEntity
	entity.random_seed = 5
	spawn(game)
	var forest := game.get_node("SunlitForest") as SunlitForest
	var player := game.get_node("Player") as CharacterBody3D
	player.global_transform = forest.standing_transform(PLACE_ON_TRAIL)
	entity.change_region(forest.walkable_area(), forest.ground_height_at)
	for frame: int in LONGEST_WAIT:
		await tree.physics_frame
		if entity.current_mode() == EntityState.Mode.ATTACK:
			break
	await _wait(FRAMES_TO_GAIN_SPEED)
	var distance := 0.0
	var previous := entity.global_position
	for frame: int in FRAMES_UNDER_FIRE:
		if is_shot and frame % FRAMES_BETWEEN_SHOTS == 0:
			entity.take_hit({}, Vector3.FORWARD, WEAK_SHOT)
		await tree.physics_frame
		distance += entity.global_position.distance_to(previous)
		previous = entity.global_position
	return distance


func _wait(frames: int) -> void:
	for frame: int in frames:
		await tree.physics_frame
