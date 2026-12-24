extends TestCase

const FRAME := 1.0 / 60.0


func test_lamp_is_steady_when_nothing_is_near() -> void:
	var flicker := LampFlicker.new(0.0)
	for _frame: int in 120:
		flicker.sense(LampFlicker.FARTHEST_THREAT + 1.0)
		assert_near(flicker.brightness_after(FRAME), 1.0, 0.001, "luz firme sem ameaca")


func test_lamp_goes_dark_beside_the_creature_and_recovers() -> void:
	var flicker := LampFlicker.new(0.0)
	var brightness := 1.0
	for _frame: int in 60:
		flicker.sense(2.0)
		brightness = flicker.brightness_after(FRAME)
	assert_near(brightness, LampFlicker.OFF_BRIGHTNESS, 0.001, "apaga com a criatura do lado")
	for _frame: int in 120:
		brightness = flicker.brightness_after(FRAME)
	assert_near(brightness, 1.0, 0.001, "volta a acender depois que ela vai embora")
