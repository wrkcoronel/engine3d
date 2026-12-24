extends TestCase

const FRAME := 1.0 / 60.0
const FRAMES := 60 * 20


func test_light_is_steady_without_a_threat() -> void:
	var flicker := FlashlightFlicker.new(4)
	for _frame: int in 120:
		assert_near(flicker.brightness_after(FRAME, 0.0), 1.0, 0.001, "sem ameaca nao pisca")


func test_light_flickers_much_more_when_the_creature_is_close() -> void:
	var uneasy := _switches_per_second(0.15)
	var terrified := _switches_per_second(1.0)
	assert_true(uneasy > 0.5, "ja falha com ele longe")
	assert_true(terrified > uneasy * 2.0, "pisca muito mais com ele perto")
	assert_true(terrified > 6.0, "pisca sem parar no pior momento")


func test_player_still_sees_most_of_the_time() -> void:
	var flicker := FlashlightFlicker.new(8)
	var lit_frames := 0
	for _frame: int in FRAMES:
		if flicker.brightness_after(FRAME, 1.0) >= FlashlightFlicker.DIMMEST_LIT:
			lit_frames += 1
	var lit_share := float(lit_frames) / FRAMES
	assert_true(lit_share > 0.5, "da para enxergar entre as falhas")


func test_light_comes_back_when_the_threat_ends() -> void:
	var flicker := FlashlightFlicker.new(2)
	for _frame: int in 60:
		flicker.brightness_after(FRAME, 1.0)
	assert_near(flicker.brightness_after(FRAME, 0.0), 1.0, 0.001, "volta firme")


func _switches_per_second(threat: float) -> float:
	var flicker := FlashlightFlicker.new(8)
	var switches := 0
	var was_lit := true
	for _frame: int in FRAMES:
		var brightness := flicker.brightness_after(FRAME, threat)
		var is_lit := brightness >= FlashlightFlicker.DIMMEST_LIT
		if is_lit != was_lit:
			switches += 1
		was_lit = is_lit
	return switches / (FRAMES * FRAME)
