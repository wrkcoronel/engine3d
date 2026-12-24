extends TestCase

const FOREST_SCENE := "res://app/forest_walk/forest_walk.tscn"
const FRAMES_PER_SECOND := 60
const LONGEST_WAIT := 100.0
const SECONDS_TO_VANISH := 3.0
const TOLERANCE := 1.0
const PLACE_ON_TRAIL := 60.0

var _entity: SpectralEntity
var _rig: PlayerRig


func test_he_leaves_and_comes_back_when_the_time_is_over() -> void:
	await _start_hunt()
	_rig.missing_weapons = 1
	await _check_he_vanishes()
	var away := await _seconds_away()
	print("        voltou depois de %.1f s sem a arma" % away)
	var shortest := WeaponSearchTruce.SEARCH_SECONDS - SECONDS_TO_VANISH - TOLERANCE
	assert_true(away >= shortest, "deu o tempo inteiro para procurar")
	assert_true(away < LONGEST_WAIT, "o tempo acabou e ele voltou mesmo assim")


func test_he_comes_back_soon_after_the_weapon_is_found() -> void:
	await _start_hunt()
	_rig.missing_weapons = 1
	await _check_he_vanishes()
	_rig.missing_weapons = 0
	var away := await _seconds_away()
	print("        voltou %.1f s depois de achar a arma" % away)
	assert_true(away >= WeaponSearchTruce.SECONDS_AFTER_FINDING - TOLERANCE, "um respiro")
	assert_true(away < WeaponSearchTruce.SEARCH_SECONDS / 2.0, "achar a arma traz ele de volta")


func _start_hunt() -> void:
	cleanup()
	var game := (load(FOREST_SCENE) as PackedScene).instantiate()
	_entity = game.get_node("Entity") as SpectralEntity
	_entity.random_seed = 5
	spawn(game)
	var forest := game.get_node("SunlitForest") as SunlitForest
	var player := game.get_node("Player") as CharacterBody3D
	player.global_transform = forest.standing_transform(PLACE_ON_TRAIL)
	_rig = PlayerRig.find(tree)
	_entity.change_region(forest.walkable_area(), forest.ground_height_at)
	await _seconds_away()


func _check_he_vanishes() -> void:
	var seconds := 0.0
	while _is_present() and seconds < LONGEST_WAIT:
		await tree.physics_frame
		seconds += 1.0 / FRAMES_PER_SECOND
	assert_true(seconds < SECONDS_TO_VANISH, "ele some em %.1f s" % seconds)


func _seconds_away() -> float:
	var seconds := 0.0
	while not _is_present() and seconds < LONGEST_WAIT:
		await tree.physics_frame
		seconds += 1.0 / FRAMES_PER_SECOND
	return seconds


func _is_present() -> bool:
	return _entity.current_mode() != EntityState.Mode.VANISHED
