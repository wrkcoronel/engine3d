extends TestCase


func test_light_flickers_inside_its_range() -> void:
	var flicker := FireFlicker.new(3)
	flicker.base_energy = 6.0
	var lowest := INF
	var highest := -INF
	for step: int in 200:
		var energy := flicker.energy_at(float(step) * 0.05)
		lowest = minf(lowest, energy)
		highest = maxf(highest, energy)
	assert_true(highest - lowest > 0.5, "a luz tremula")
	assert_true(lowest > 6.0 * (1.0 - flicker.flicker_amount) - 0.01, "nunca apaga")
	assert_true(flicker.offset_at(1.0).length() <= flicker.sway_distance * 1.5, "balanca pouco")
