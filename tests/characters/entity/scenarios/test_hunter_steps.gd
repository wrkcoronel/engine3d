extends TestCase

const FOREST_SCENE := "res://app/forest_walk/forest_walk.tscn"
const FRAMES_TO_WATCH := 1200
const FEWEST_STEPS := 5
const PLACE_ON_TRAIL := 150.0

var _steps := 0


func test_his_steps_are_heard_while_he_hunts() -> void:
	var game := (load(FOREST_SCENE) as PackedScene).instantiate()
	var entity := game.get_node("Entity") as SpectralEntity
	entity.random_seed = 5
	spawn(game)
	var forest := game.get_node("SunlitForest") as SunlitForest
	var player := game.get_node("Player") as CharacterBody3D
	player.global_transform = forest.standing_transform(PLACE_ON_TRAIL)
	(entity.get_node("Body") as EntityBody).footstep.connect(_count_step)
	entity.change_region(forest.walkable_area(), forest.ground_height_at)
	for frame: int in FRAMES_TO_WATCH:
		await tree.physics_frame
	print("        %d pisadas em 20 s" % _steps)
	assert_true(_steps >= FEWEST_STEPS, "as pisadas dele fazem barulho")


func _count_step() -> void:
	_steps += 1
