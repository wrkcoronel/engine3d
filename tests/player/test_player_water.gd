extends TestCase


func test_submersion_depth_is_zero_above_water_or_without_water() -> void:
	assert_near(PlayerWater.submersion_depth(1.0, NAN), 0.0, 0.001, "sem agua profundidade zero")
	assert_near(PlayerWater.submersion_depth(0.5, 0.0), 0.0, 0.001, "acima da superficie zero")
	assert_near(PlayerWater.submersion_depth(-1.0, -0.04), 0.96, 0.001, "abaixo mede profundidade")


func test_speed_multiplier_slows_player_in_deeper_water() -> void:
	assert_near(PlayerWater.speed_multiplier(0.0), 1.0, 0.001, "fora da agua velocidade normal")
	var knee_deep := PlayerWater.speed_multiplier(0.45)
	var chest_deep := PlayerWater.speed_multiplier(1.0)
	assert_true(knee_deep < 1.0 and knee_deep > chest_deep, "agua mais funda freia mais")
	assert_near(chest_deep, PlayerWater.MIN_SPEED_MULTIPLIER, 0.001, "atinge arrasto maximo")


func test_swimming_controls_move_up_down_and_float() -> void:
	var rising := PlayerWater.vertical_velocity(0.0, 1.0, true, false, 0.1)
	var diving := PlayerWater.vertical_velocity(0.0, 1.0, false, true, 0.1)
	var floating := PlayerWater.vertical_velocity(0.0, 1.2, false, false, 0.1)
	assert_true(rising > 0.0, "espaco nada para cima")
	assert_true(diving < 0.0, "agachar mergulha para baixo")
	assert_true(floating > 0.0, "flutuabilidade empurra para cima quando fundo")


func test_lens_wetness_triggers_on_emerge_and_dries_over_time() -> void:
	var underwater := PlayerWater.update_wetness(0.0, true, false, 0.1)
	assert_near(underwater, 0.0, 0.001, "submerso nao mostra gotas na lente")
	var emerged := PlayerWater.update_wetness(0.0, false, true, 0.1)
	assert_near(emerged, 1.0, 0.001, "ao sair da agua lente fica molhada")
	var drying := PlayerWater.update_wetness(emerged, false, false, 1.0)
	assert_true(drying < 1.0 and drying > 0.0, "gotas secam gradualmente")
