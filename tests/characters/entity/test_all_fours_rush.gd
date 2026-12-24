extends TestCase

const FRAME := 1.0 / 60.0
const CHASES := 200


func _random() -> RandomNumberGenerator:
	var random := RandomNumberGenerator.new()
	random.seed = 8
	return random


func _rush_with_chance(chance: float) -> AllFoursRush:
	var rush := AllFoursRush.new()
	rush.chance = chance
	return rush


func _chasing_brain() -> EntityBrain:
	var brain := EntityBrain.new()
	brain.mode = EntityState.Mode.ATTACK
	return brain


func _starts_running(rush: AllFoursRush, random: RandomNumberGenerator) -> bool:
	rush.advance(FRAME, EntityBrain.new(), random)
	rush.advance(FRAME, _chasing_brain(), random)
	return rush.is_on()


func test_without_chance_he_only_walks() -> void:
	var rush := _rush_with_chance(0.0)
	var random := _random()
	for chase: int in CHASES:
		assert_true(not _starts_running(rush, random), "vem andando")


func test_he_runs_more_often_than_he_walks_and_never_walks_twice_in_a_row() -> void:
	var rush := _rush_with_chance(0.65)
	var random := _random()
	var runs := 0
	var walked_before := false
	for chase: int in CHASES:
		var is_running := _starts_running(rush, random)
		assert_true(is_running or not walked_before, "duas andando seguidas nao")
		walked_before = not is_running
		if is_running:
			runs += 1
	assert_true(runs > CHASES * 0.6, "corre na maioria das vezes")
	assert_true(runs < CHASES * 0.9, "mas as vezes vem andando")


func test_the_run_ends_and_the_player_gets_a_chance_to_escape() -> void:
	var rush := _rush_with_chance(1.0)
	var random := _random()
	assert_true(_starts_running(rush, random), "comecou a correr")
	var brain := _chasing_brain()
	rush.advance(AllFoursRush.LONGEST_SECONDS, brain, random)
	assert_true(not rush.is_on(), "cansou")
	rush.advance(FRAME, brain, random)
	assert_true(not rush.is_on(), "nao recomeca na mesma cacada")


func test_resting_after_a_grab_ends_the_run() -> void:
	var rush := _rush_with_chance(1.0)
	var random := _random()
	assert_true(_starts_running(rush, random), "comecou a correr")
	var brain := _chasing_brain()
	brain.rest(1.4)
	rush.advance(FRAME, brain, random)
	brain.rest_time = 0.0
	rush.advance(FRAME, brain, random)
	assert_true(not rush.is_on(), "depois do agarrao volta a andar")


func test_he_stays_down_when_slowing_around_an_obstacle() -> void:
	assert_true(_quad_at_speed(5.2, true) > 0.9, "na investida continua de quatro")
	assert_true(_quad_at_speed(5.2, false) < 0.5, "na corrida comum ja teria levantado")
	assert_true(_quad_at_speed(3.2, true) < 0.1, "andando fica em pe")


func _quad_at_speed(speed: float, is_rushing: bool) -> float:
	var gait := HunterGait.new()
	gait.is_rushing = is_rushing
	for frame: int in 180:
		gait.advance(FRAME, speed, 3.0, 7.4, false)
		gait.advance_stride(FRAME, false)
	return gait.quad
