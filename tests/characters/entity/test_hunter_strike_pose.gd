extends TestCase

const WINDUP := 0.45


func test_rest_pose_has_no_weight() -> void:
	assert_eq(HunterStrikePose.at_rest().weight, 0.0, "sem golpe, sem peso")


func test_contact_uses_the_strike_values() -> void:
	var pose := HunterStrikePose.sweep(WINDUP, WINDUP, false)
	var strike_arm: float = HunterMotionValues.ATTACK["arm"][2]
	assert_near(pose.arm, strike_arm, 0.001, "braco no ponto do contato")
	assert_near(pose.weight, 1.0, 0.001, "golpe com peso total")


func test_left_sweep_mirrors_the_turn() -> void:
	var right := HunterStrikePose.sweep(WINDUP, WINDUP, false)
	var left := HunterStrikePose.sweep(WINDUP, WINDUP, true)
	assert_near(left.yaw, -right.yaw, 0.001, "giro espelhado")
	assert_near(left.roll, -right.roll, 0.001, "ombro espelhado")
