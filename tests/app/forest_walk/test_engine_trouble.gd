extends TestCase

const START_ALONG := 14.0
const MOUTH_ALONG := 214.0
const STEP_SECONDS := 1.0 / 60.0
const DRIVING_SPEED := 12.0


func test_engine_is_healthy_at_the_start() -> void:
	var trouble := _after_driving_to(START_ALONG + 20.0, 0.0)
	assert_eq(trouble.smoke(), 0.0, "comeca sem fumaca")
	assert_eq(trouble.power(), 1.0, "comeca com forca")


func test_engine_smokes_and_weakens_near_the_trail() -> void:
	var trouble := _after_driving_to(MOUTH_ALONG, 0.0)
	assert_eq(trouble.smoke(), 1.0, "chega fumegando")
	assert_true(trouble.power() <= EngineTrouble.WEAKEST_POWER, "quase sem forca")
	assert_true(not trouble.is_dead, "ainda da para encostar")


func test_engine_dies_when_the_car_stops_off_the_road() -> void:
	var trouble := _after_driving_to(MOUTH_ALONG - 10.0, 5.0)
	assert_true(not trouble.is_dead, "andando ainda funciona")
	trouble.advance(MOUTH_ALONG - 10.0, 5.0, 0.0, STEP_SECONDS)
	assert_true(trouble.is_dead, "parou no acostamento, morreu")
	assert_eq(trouble.power(), 0.0, "nao pega mais")


func test_engine_dies_if_the_driver_never_pulls_over() -> void:
	var trouble := _after_driving_to(MOUTH_ALONG + 40.0, 0.0)
	assert_true(trouble.is_dead, "nao da para fugir da pane")


func test_waiting_forever_also_breaks_the_car() -> void:
	var trouble := EngineTrouble.new(START_ALONG, MOUTH_ALONG)
	trouble.advance(START_ALONG, 0.0, 0.0, EngineTrouble.PATIENCE_SECONDS * 1.2)
	assert_true(trouble.is_dead, "a abertura nunca prende o jogador")


func _after_driving_to(along: float, road_distance: float) -> EngineTrouble:
	var trouble := EngineTrouble.new(START_ALONG, MOUTH_ALONG)
	trouble.advance(along, road_distance, DRIVING_SPEED, STEP_SECONDS)
	return trouble
