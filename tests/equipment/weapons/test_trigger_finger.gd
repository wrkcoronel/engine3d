extends TestCase

const FRAME := 1.0 / 60.0


func test_finger_rests_beside_the_trigger_guard() -> void:
	var finger := TriggerFinger.new()
	finger.update(FRAME, 0, false, 0.0)
	assert_eq(finger.amount, 0.0, "o dedo fica fora do gatilho")


func test_finger_is_on_the_trigger_in_the_frame_of_the_shot() -> void:
	var finger := TriggerFinger.new()
	finger.update(FRAME, 1, false, 0.0)
	assert_eq(finger.amount, 1.0, "quem atira tem o dedo no gatilho")


func test_finger_goes_to_the_trigger_when_aiming_and_returns_later() -> void:
	var finger := TriggerFinger.new()
	for frame: int in 30:
		finger.update(FRAME, 0, false, 1.0)
	assert_eq(finger.amount, 1.0, "mirando o dedo vai ao gatilho")
	for frame: int in 30:
		finger.update(FRAME, 0, false, 0.0)
	assert_eq(finger.amount, 0.0, "sem mirar o dedo volta")
