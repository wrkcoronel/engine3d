extends TestCase


func test_gaze_turns_toward_the_target_within_the_neck_limits() -> void:
	var ahead := EntityGaze.angles_toward(Vector3(0.0, 0.0, 5.0))
	assert_near(ahead.length(), 0.0, 0.001, "alvo em frente nao vira a cabeca")
	var lower_left := EntityGaze.angles_toward(Vector3(1.0, -1.0, 3.0))
	assert_true(lower_left.x > 0.0, "vira para o lado do alvo")
	assert_true(lower_left.y > 0.0, "abaixa para o alvo mais baixo")
	var behind := EntityGaze.angles_toward(Vector3(1.0, 0.0, -5.0))
	assert_near(behind.x, EntityGaze.WIDEST_YAW, 0.001, "o pescoco nao da a volta")
