extends TestCase


func test_level_stays_between_off_and_full() -> void:
	var flicker := HouseFlicker.new(31)
	var saw_off := false
	var saw_bright := false
	for step: int in range(400):
		var level := flicker.level_at(float(step) * 0.05)
		assert_true(level >= 0.0, "nivel nunca fica negativo")
		assert_true(level <= 1.0, "nivel nunca passa de 1")
		if level == 0.0:
			saw_off = true
		if level > 0.85:
			saw_bright = true
	assert_true(saw_off, "a lampada apaga as vezes")
	assert_true(saw_bright, "e acende quase sempre")


func test_same_seed_gives_same_flicker() -> void:
	var first := HouseFlicker.new(7)
	var second := HouseFlicker.new(7)
	for step: int in range(50):
		var seconds := float(step) * 0.13
		assert_near(first.level_at(seconds), second.level_at(seconds), 0.0001, "mesma semente")


func test_without_off_chance_never_goes_dark() -> void:
	var flicker := HouseFlicker.new(47)
	flicker.off_chance = 0.0
	flicker.dim_chance = 0.4
	flicker.dim_level = 0.55
	for step: int in range(200):
		assert_true(flicker.level_at(float(step) * 0.05) >= 0.55, "a TV nunca apaga")
