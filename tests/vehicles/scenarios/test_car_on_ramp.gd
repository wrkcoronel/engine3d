extends TestCase

const RAMP_CENTER_X := 20.0
const FLAT_GROUND := Vector3(-40.0, 0.1, 60.0)
const MAX_WHEEL_SINK := -0.05
const JUMP_SPEED := 25.0
const LAUNCH_TICKS := 120


func test_climbs_slowly_without_bouncing() -> void:
	var scenario := CarScenario.new()
	scenario.start(self, Vector3(RAMP_CENTER_X, 0.1, 6.0), 0.0)
	await scenario.drive(360, CarScenario.hold_speed(5.0))
	assert_true(scenario.floor_changes_near_ramp <= 2, "sobe sem alternar entre chao e ar")
	assert_true(scenario.worst_wheel_sink > MAX_WHEEL_SINK, "nenhuma roda entra no chao")
	assert_true(scenario.car.global_position.z < -15.0, "devagar ainda sobe a rampa")


func test_fast_car_jumps_from_ramp_top() -> void:
	var scenario := CarScenario.new()
	scenario.start(self, Vector3(RAMP_CENTER_X, 0.1, 35.0), 0.0)
	scenario.launch(JUMP_SPEED)
	await scenario.drive(300, CarScenario.hold_speed(JUMP_SPEED))
	print("salto: roda mais afundada %.3f m" % scenario.worst_wheel_sink)
	assert_true(scenario.takeoff_climb_speed > 4.0, "sai do topo subindo, nao reto")
	assert_true(scenario.floor_changes_near_ramp <= 3, "sobe sem tremer")
	assert_true(scenario.worst_wheel_sink > MAX_WHEEL_SINK, "nenhuma roda entra no chao")


func test_reverses_down_the_ramp() -> void:
	var scenario := CarScenario.new()
	scenario.start(self, Vector3(RAMP_CENTER_X, 4.2, -20.0), 0.0)
	await scenario.drive(300, _reverse)
	assert_true(scenario.car.global_position.z > -5.0, "de re desce a rampa ate o chao")
	assert_true(scenario.worst_wheel_sink > MAX_WHEEL_SINK, "nenhuma roda entra no chao")


func test_rolls_back_down_ramp_with_gravity() -> void:
	var scenario := CarScenario.new()
	scenario.start(self, Vector3(RAMP_CENTER_X, 4.2, -20.0), 0.0)
	await scenario.drive(300, _release_everything)
	assert_true(scenario.car.global_position.z > -5.0, "de frente para cima desce pela gravidade")
	assert_true(scenario.worst_wheel_sink > MAX_WHEEL_SINK, "nenhuma roda entra no chao")


func test_rolls_forward_down_ramp_with_gravity() -> void:
	var scenario := CarScenario.new()
	scenario.start(self, Vector3(RAMP_CENTER_X, 4.2, -20.0), 180.0)
	await scenario.drive(300, _release_everything)
	assert_true(scenario.car.global_position.z > -5.0, "de frente para baixo desce pela gravidade")
	assert_true(scenario.worst_wheel_sink > MAX_WHEEL_SINK, "nenhuma roda entra no chao")


func test_parked_car_stays_still_on_ramp() -> void:
	var scenario := CarScenario.new()
	scenario.start(self, Vector3(RAMP_CENTER_X, 4.2, -20.0), 0.0)
	scenario.car.parking_brake_engaged = true
	await scenario.drive(60, _release_everything)
	var parked_at := scenario.car.global_position
	await scenario.drive(600, _release_everything)
	var drift := scenario.car.global_position.distance_to(parked_at)
	assert_true(drift < 0.02, "estacionado na rampa o carro nao se mexe")


func test_parked_car_facing_down_stays_still_on_ramp() -> void:
	var scenario := CarScenario.new()
	scenario.start(self, Vector3(RAMP_CENTER_X, 4.2, -20.0), 180.0)
	scenario.car.parking_brake_engaged = true
	await scenario.drive(60, _release_everything)
	var parked_at := scenario.car.global_position
	await scenario.drive(600, _release_everything)
	var drift := scenario.car.global_position.distance_to(parked_at)
	assert_true(drift < 0.02, "estacionado de frente para baixo o carro nao se mexe")


func test_releasing_parking_brake_rolls_down_ramp() -> void:
	var scenario := CarScenario.new()
	scenario.start(self, Vector3(RAMP_CENTER_X, 4.2, -20.0), 0.0)
	scenario.car.parking_brake_engaged = true
	await scenario.drive(120, _release_everything)
	scenario.car.parking_brake_engaged = false
	await scenario.drive(300, _release_everything)
	assert_true(scenario.car.global_position.z > -5.0, "soltando o freio de mao o carro desce")


func test_handbrake_drags_front_wheel_drive_launch() -> void:
	var free_scenario := CarScenario.new()
	free_scenario.start(self, FLAT_GROUND, 0.0)
	await free_scenario.drive(LAUNCH_TICKS, _full_throttle)
	var moved_free := free_scenario.car.global_position.distance_to(FLAT_GROUND)
	cleanup()
	var scenario := CarScenario.new()
	scenario.start(self, FLAT_GROUND, 0.0)
	await scenario.drive(LAUNCH_TICKS, _burnout)
	var moved_with_handbrake := scenario.car.global_position.distance_to(FLAT_GROUND)
	var message := "com o freio de mao puxado a tracao dianteira arrasta o carro mais devagar"
	assert_true(moved_with_handbrake < moved_free * 0.6, message)
	await scenario.drive(60, _full_throttle)
	var speed := scenario.car.linear_velocity.length()
	assert_true(speed > 3.0, "soltando o freio de mao o carro arranca")


func _reverse(driven_car: Car) -> void:
	driven_car.input.throttle = -1.0


func _release_everything(driven_car: Car) -> void:
	driven_car.input.clear()


func _burnout(driven_car: Car) -> void:
	driven_car.input.throttle = 1.0
	driven_car.input.handbraking = true


func _full_throttle(driven_car: Car) -> void:
	driven_car.input.throttle = 1.0
	driven_car.input.handbraking = false
