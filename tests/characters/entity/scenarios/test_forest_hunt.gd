extends TestCase

const FOREST_SCENE := "res://app/forest_walk/forest_walk.tscn"
const FRAMES_PER_SECOND := 60
const LONGEST_HUNT_SECONDS := 100
const PLACES_ALONG_TRAIL: Array[float] = [25.0, 95.0, 194.0]


func test_vulto_reaches_and_hurts_a_player_standing_in_the_forest() -> void:
	await _check_hunt(false)


func test_hunter_reaches_and_hurts_a_player_standing_in_the_forest() -> void:
	await _check_hunt(true)


func _check_hunt(as_hunter: bool) -> void:
	var game := (load(FOREST_SCENE) as PackedScene).instantiate()
	(game.get_node("Entity") as SpectralEntity).random_seed = 5
	spawn(game)
	var entity := game.get_node("Entity") as SpectralEntity
	var forest := game.get_node("SunlitForest") as SunlitForest
	var player := game.get_node("Player") as CharacterBody3D
	var health := game.get_node("Health") as PlayerHealth
	entity.set_hunter(as_hunter)
	for place: float in PLACES_ALONG_TRAIL:
		player.global_transform = forest.standing_transform(place)
		health.health = PlayerHealth.MAX_HEALTH
		entity.change_region(forest.walkable_area(), forest.ground_height_at)
		var seconds := await _seconds_until_hurt(health)
		print("        golpe aos %.0f m da trilha em %.1f s" % [place, seconds])
		assert_true(seconds < LONGEST_HUNT_SECONDS, "alcanca o jogador aos %.0f m" % place)


func _seconds_until_hurt(health: PlayerHealth) -> float:
	for frame: int in LONGEST_HUNT_SECONDS * FRAMES_PER_SECOND:
		await tree.physics_frame
		if health.health < PlayerHealth.MAX_HEALTH:
			return float(frame) / FRAMES_PER_SECOND
	return LONGEST_HUNT_SECONDS
