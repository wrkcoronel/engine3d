extends TestCase


func test_steers_to_the_side_of_the_target() -> void:
	var to_the_right := OpeningAutopilot.steering_toward(Vector3(2.0, 0.0, -7.0))
	var to_the_left := OpeningAutopilot.steering_toward(Vector3(-2.0, 0.0, -7.0))
	assert_true(to_the_right < 0.0, "alvo a direita vira para a direita")
	assert_true(to_the_left > 0.0, "alvo a esquerda vira para a esquerda")


func test_brakes_near_the_end_and_speeds_up_far_from_it() -> void:
	assert_near(OpeningAutopilot.throttle_for(0.0, 100.0), 1.0, 0.001, "acelera na estrada")
	assert_true(OpeningAutopilot.throttle_for(10.0, 5.0) < 0.0, "freia perto do acostamento")
	assert_near(OpeningAutopilot.throttle_for(0.0, 0.0), 0.0, 0.001, "parado no fim")


func test_shifts_up_as_the_car_gets_faster() -> void:
	assert_eq(OpeningAutopilot.gear_for(1.0), 1, "sai em primeira")
	assert_eq(OpeningAutopilot.gear_for(7.0), 2, "segunda")
	assert_eq(OpeningAutopilot.gear_for(11.0), 3, "terceira")
