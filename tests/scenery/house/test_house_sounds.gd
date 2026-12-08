extends TestCase


func test_hum_loops_for_one_second() -> void:
	var hum := HouseSounds.hum()
	assert_eq(hum.loop_mode, AudioStreamWAV.LOOP_FORWARD, "zumbido repete sem parar")
	assert_eq(hum.loop_end, HouseSounds.MIX_RATE, "um segundo de som")
	assert_eq(hum.data.size(), HouseSounds.MIX_RATE * 2, "16 bits por amostra")


func test_clock_ticks_and_rests() -> void:
	var ticking := HouseSounds.ticking()
	var rest_index := int(HouseSounds.MIX_RATE * 0.5)
	assert_eq(ticking.data.decode_s16(rest_index * 2), 0, "silencio entre o tic e o tac")
	var loudest := 0
	for index: int in range(int(HouseSounds.MIX_RATE * HouseSounds.TICK_SECONDS)):
		loudest = maxi(loudest, absi(ticking.data.decode_s16(index * 2)))
	assert_true(loudest > 1000, "o tic faz barulho")


func test_player_does_not_play_without_audio() -> void:
	var player := HouseSounds.player("Test", HouseSounds.static_noise(), Vector3.ONE, -20.0, 8.0)
	assert_eq(player.position, Vector3.ONE, "fica no lugar pedido")
	assert_near(player.max_distance, 8.0, 0.001, "alcance")
	assert_true(not player.autoplay, "no modo sem tela nao toca")
	player.free()
