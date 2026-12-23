extends TestCase

const FRAME := 1.0 / 60.0
const TURN := 0.2
const WALK := Vector3(3.2, 0.0, 0.0)
const TAP_FRAMES := 6


func test_hand_stays_behind_when_the_body_turns() -> void:
	var hand := GunHandInertia.new()
	_run(hand, Basis.IDENTITY, 1)
	hand.update(FRAME, Basis(Vector3.UP, TURN), Vector3.ZERO, 1.0)
	assert_true(hand.rotation.y < -0.1, "virou para a esquerda, a mao fica para a direita")


func test_hand_overshoots_and_then_settles() -> void:
	var hand := GunHandInertia.new()
	var turned := Basis(Vector3.UP, TURN)
	_run(hand, Basis.IDENTITY, 1)
	var farthest := 0.0
	for _frame: int in 60:
		hand.update(FRAME, turned, Vector3.ZERO, 1.0)
		farthest = maxf(farthest, hand.rotation.y)
	assert_true(farthest > 0.02, "passa um pouco do ponto")
	_run(hand, turned, 120)
	var largest_breath := GunHandInertia.BREATH_TURN.y + 0.001
	assert_true(absf(hand.rotation.y) <= largest_breath, "assenta e sobra so a respiracao")


func test_hand_is_the_same_at_low_and_high_frame_rate() -> void:
	var slow := _turn_after(1.0 / 30.0, 6)
	var fast := _turn_after(1.0 / 120.0, 24)
	assert_near(slow, fast, 0.02, "mesmo atraso com fps diferente")


func test_zero_strength_keeps_the_hand_still() -> void:
	var hand := GunHandInertia.new()
	hand.update(FRAME, Basis.IDENTITY, Vector3.ZERO, 0.0)
	hand.update(FRAME, Basis(Vector3.UP, TURN), Vector3(5.0, 0.0, 0.0), 0.0)
	assert_near(hand.rotation.length(), 0.0, 0.0001, "sem inercia a mao nao gira")
	assert_near(hand.position.length(), 0.0, 0.0001, "sem inercia a mao nao anda")


func test_a_quick_step_does_not_punch_the_hand() -> void:
	var hand := GunHandInertia.new()
	_run(hand, Basis.IDENTITY, 1)
	var previous := hand.position
	var largest_jump := 0.0
	var farthest := 0.0
	for frame: int in 60:
		var velocity := Vector3.ZERO
		if frame < TAP_FRAMES:
			velocity = WALK
		hand.update(FRAME, Basis.IDENTITY, velocity, 1.0)
		largest_jump = maxf(largest_jump, hand.position.distance_to(previous))
		farthest = maxf(farthest, hand.position.length())
		previous = hand.position
	assert_true(largest_jump < 0.004, "a mao desliza, nao pula de um quadro para o outro")
	assert_true(farthest < 0.015, "um toque na tecla mexe pouco a arma")


func test_hand_stays_behind_when_the_body_starts_walking() -> void:
	var hand := GunHandInertia.new()
	_run(hand, Basis.IDENTITY, 1)
	for _frame: int in 8:
		hand.update(FRAME, Basis.IDENTITY, WALK, 1.0)
	assert_true(hand.position.x < -0.004, "andou para a direita, a mao atrasa para a esquerda")


func _turn_after(frame_time: float, frames: int) -> float:
	var hand := GunHandInertia.new()
	hand.update(frame_time, Basis.IDENTITY, Vector3.ZERO, 1.0)
	for _frame: int in frames:
		hand.update(frame_time, Basis(Vector3.UP, TURN), Vector3.ZERO, 1.0)
	return hand.rotation.y


func _run(hand: GunHandInertia, view: Basis, frames: int) -> void:
	for _frame: int in frames:
		hand.update(FRAME, view, Vector3.ZERO, 1.0)
