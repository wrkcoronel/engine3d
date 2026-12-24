extends TestCase

const FOREST_SCENE := "res://app/forest_walk/forest_walk.tscn"
const FRAMES_PER_SECOND := 60
const LONGEST_WAIT := 40.0
const PLACES_ALONG_TRAIL: Array[float] = [85.0, 110.0, 185.0]
const ON_ALL_FOURS := 0.8

var _entity: SpectralEntity
var _forest: SunlitForest
var _player: CharacterBody3D


func test_hunter_comes_running_on_all_fours_and_reaches_the_player() -> void:
	for place: float in PLACES_ALONG_TRAIL:
		_open_forest()
		_player.global_transform = _forest.standing_transform(place)
		_entity.change_region(_forest.walkable_area(), _forest.ground_height_at)
		var strongest_quad := await _strongest_quad_until_the_grab()
		assert_true(strongest_quad > ON_ALL_FOURS, "veio de quatro aos %.0f m" % place)
		assert_true(_is_player_captive(), "e alcancou o jogador aos %.0f m" % place)


func _open_forest() -> void:
	cleanup()
	var game := (load(FOREST_SCENE) as PackedScene).instantiate() as Node3D
	_entity = game.get_node("Entity") as SpectralEntity
	_entity.random_seed = 5
	_entity.rush_chance = 1.0
	spawn(game)
	_forest = game.get_node("SunlitForest") as SunlitForest
	_player = game.get_node("Player") as CharacterBody3D


func _strongest_quad_until_the_grab() -> float:
	var strongest := 0.0
	var fastest := 0.0
	var seconds := 0.0
	while seconds < LONGEST_WAIT and not _is_player_captive():
		await tree.physics_frame
		seconds += 1.0 / FRAMES_PER_SECOND
		strongest = maxf(strongest, _quad())
		fastest = maxf(fastest, Vector2(_entity.velocity.x, _entity.velocity.z).length())
	print("        %.1f s, %.1f m/s, de quatro %.2f" % [seconds, fastest, strongest])
	return strongest


func _is_player_captive() -> bool:
	return PlayerRig.find(tree).captivity.is_active()


func _quad() -> float:
	var body := _entity.get_node("Body") as EntityBody
	var motion: RefCounted = body.get("_motion")
	var gait: HunterGait = motion.get("_gait")
	return gait.quad
