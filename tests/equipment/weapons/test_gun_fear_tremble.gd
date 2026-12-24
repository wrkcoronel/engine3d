extends TestCase

const FRAME := 1.0 / 60.0
const LONG_WATCH := 1200
const LARGEST_SHIFT := 0.05
const LARGEST_TURN := 0.2
const LARGEST_STEP := 0.004
const LARGEST_TURN_STEP := 0.03


func test_without_fear_the_gun_does_not_move() -> void:
	var tremble := GunFearTremble.new()
	for frame: int in 300:
		tremble.update(FRAME, 0.0, 0.0, 0.0)
		assert_eq(tremble.position, Vector3.ZERO, "sem medo a arma nao sai do lugar")
		assert_eq(tremble.rotation, Vector3.ZERO, "sem medo a arma nao gira")


func test_more_fear_means_more_tremble() -> void:
	var subtle := _average_turn(0.25, 0.0, 0.0)
	var strong := _average_turn(0.7, 0.0, 0.0)
	var panic := _average_turn(1.0, 0.0, 0.0)
	assert_true(subtle > 0.0, "medo pequeno ja aparece")
	assert_true(strong > subtle * 2.0, "medo forte treme bem mais")
	assert_true(panic > strong, "panico treme mais que tudo")


func test_aiming_and_handling_parts_reduce_but_never_stop_the_tremble() -> void:
	var loose := _average_turn(1.0, 0.0, 0.0)
	var aimed := _average_turn(1.0, 1.0, 0.0)
	var handling := _average_turn(1.0, 0.0, 1.0)
	assert_true(aimed < loose * 0.5, "mirando treme menos")
	assert_true(aimed > 0.0, "mirando ainda treme")
	assert_true(handling < loose, "recarregando treme menos")
	assert_true(handling > 0.0, "recarregando ainda treme")


func test_tremble_is_bounded_and_never_jumps() -> void:
	var tremble := GunFearTremble.new()
	var last_position := Vector3.ZERO
	var last_rotation := Vector3.ZERO
	var farthest := 0.0
	var widest := 0.0
	var largest_step := 0.0
	var largest_turn_step := 0.0
	for frame: int in LONG_WATCH:
		tremble.update(FRAME, 1.0, 0.0, 0.0)
		farthest = maxf(farthest, tremble.position.length())
		widest = maxf(widest, tremble.rotation.length())
		largest_step = maxf(largest_step, tremble.position.distance_to(last_position))
		largest_turn_step = maxf(largest_turn_step, tremble.rotation.distance_to(last_rotation))
		last_position = tremble.position
		last_rotation = tremble.rotation
	assert_true(farthest < LARGEST_SHIFT, "desvio maximo %.3f m" % farthest)
	assert_true(widest < LARGEST_TURN, "giro maximo %.3f rad" % widest)
	assert_true(largest_step < LARGEST_STEP, "maior passo %.4f m" % largest_step)
	assert_true(largest_turn_step < LARGEST_TURN_STEP, "maior giro %.4f rad" % largest_turn_step)


func test_tremble_fades_when_the_fear_goes_away() -> void:
	var tremble := GunFearTremble.new()
	for frame: int in 120:
		tremble.update(FRAME, 1.0, 0.0, 0.0)
	tremble.update(FRAME, 0.0, 0.0, 0.0)
	assert_true(tremble.strength > 0.8, "o tremor nao some de um quadro para o outro")
	for frame: int in 60:
		tremble.update(FRAME, 0.0, 0.0, 0.0)
	assert_eq(tremble.position, Vector3.ZERO, "o tremor termina parado")


func test_fingers_only_shiver_with_fear() -> void:
	var tremble := GunFearTremble.new()
	var hands: Array[HeldHand] = [HeldHand.new(), HeldHand.new()]
	tremble.update(FRAME, 0.0, 0.0, 0.0)
	tremble.shiver(hands)
	assert_eq(hands[0].finger_bends, HeldHand.new().finger_bends, "sem medo os dedos ficam")
	for frame: int in 60:
		tremble.update(FRAME, 1.0, 0.0, 0.0)
	tremble.shiver(hands)
	assert_true(hands[0].finger_bends != HeldHand.new().finger_bends, "com medo os dedos mexem")


func _average_turn(fear: float, aim_amount: float, small_parts_amount: float) -> float:
	var tremble := GunFearTremble.new()
	var total := 0.0
	for frame: int in LONG_WATCH:
		tremble.update(FRAME, fear, aim_amount, small_parts_amount)
		total += tremble.rotation.length()
	return total / LONG_WATCH
