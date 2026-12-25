extends TestCase

const OLD_CAR_SCENE := "res://contexts/transport/vehicles/old_car/old_car.tscn"
const TOLERANCE := 0.001


func test_o_volante_e_os_pedais_seguem_os_comandos() -> void:
	var car := _spawn_car()
	var steering_wheel := _part(car, OldCarSteeringWheel.WHEEL_NAME)
	var top_in_wheel := steering_wheel.basis.inverse() * Vector3(0.0, 0.17, -0.07)
	var controls := _driving_controls()
	controls.steer_angle = 0.2
	controls.throttle = 1.0
	_run_cabin(car, controls, 1.0)
	var top := steering_wheel.basis * top_in_wheel
	assert_true(top.x < -0.05, "virando a esquerda, o topo do volante vai para a esquerda")
	var accelerator := _part(car, OldCarPedals.ACCELERATOR_NAME)
	var brake := _part(car, OldCarPedals.BRAKE_NAME)
	assert_near(accelerator.rotation.x, OldCarPedals.PRESSED_ANGLE, 0.01, "acelerador no fundo")
	assert_near(brake.rotation.x, 0.0, 0.01, "freio solto")
	controls.is_braking = true
	_run_cabin(car, controls, 1.0)
	assert_near(brake.rotation.x, OldCarPedals.PRESSED_ANGLE, 0.01, "freio no fundo")
	assert_near(accelerator.rotation.x, 0.0, 0.01, "acelerador solto")


func test_o_freio_de_mao_sobe_e_desce() -> void:
	var car := _spawn_car()
	var lever := _part(car, OldCarHandbrake.LEVER_NAME)
	assert_near(lever.rotation.x, OldCarHandbrake.PULLED_ANGLE, 0.01, "estacionado fica puxado")
	var controls := _driving_controls()
	_run_cabin(car, controls, 1.0)
	assert_near(lever.rotation.x, 0.0, 0.01, "dirigindo fica solto")
	controls.is_handbrake_pulled = true
	_run_cabin(car, controls, 1.0)
	assert_near(lever.rotation.x, OldCarHandbrake.PULLED_ANGLE, 0.01, "puxado de novo")


func test_a_alavanca_de_cambio_vai_para_cada_marcha() -> void:
	var car := _spawn_car()
	var lever := _part(car, OldCarGearLever.LEVER_NAME)
	var controls := _driving_controls()
	var tops: Array[Vector3] = []
	for gear: int in OldCarGearLever.SLOT_OF_GEAR:
		controls.gear = gear
		_run_cabin(car, controls, 1.5)
		var top := lever.basis * Vector3.UP
		for other_top: Vector3 in tops:
			assert_true(top.distance_to(other_top) > 0.1, "a marcha %d tem lugar proprio" % gear)
		tops.append(top)


func test_a_alavanca_passa_pelo_ponto_morto_para_trocar_de_coluna() -> void:
	var slot := Vector2(-1.0, -1.0)
	var target := Vector2(0.0, 1.0)
	for step: int in 60:
		var next_slot := OldCarGearLever.slot_after(slot, target, 0.1)
		if not is_equal_approx(next_slot.x, slot.x):
			assert_near(next_slot.y, 0.0, TOLERANCE, "so anda de lado no ponto morto")
		slot = next_slot
	assert_true(slot.is_equal_approx(target), "chega na terceira")


func test_os_ponteiros_mostram_velocidade_e_giro() -> void:
	var car := _spawn_car()
	var controls := _driving_controls()
	controls.speed = 80.0 / CarTelemetryFrame.KMH_PER_METER_PER_SECOND
	controls.engine_rpm = 3000.0
	(car.get_node("Cabin") as OldCarCabin).set_driver_present(true)
	_run_cabin(car, controls, 3.0)
	for needle_name: String in [OldCarGauges.SPEED_NEEDLE_NAME, OldCarGauges.RPM_NEEDLE_NAME]:
		var up := _part(car, needle_name).basis * Vector3.UP
		assert_true(up.normalized().y > 0.98, "%s no meio da escala aponta para cima" % needle_name)


func test_o_ponteiro_varre_o_mostrador_no_sentido_horario() -> void:
	var rest := OldCarGauges.needle_angle(0.0)
	var end := OldCarGauges.needle_angle(1.0)
	assert_true(end < rest, "o ponteiro gira no sentido horario")
	assert_near(OldCarGauges.needle_angle(3.0), end, TOLERANCE, "o ponteiro para no fim da escala")


func _spawn_car() -> OldCar:
	var car := (load(OLD_CAR_SCENE) as PackedScene).instantiate() as OldCar
	car.input.from_keyboard = false
	spawn(car)
	return car


func _part(car: OldCar, part_name: String) -> Node3D:
	return car.get_node("Visual/Model").get_node(part_name) as Node3D


func _driving_controls() -> OldCarControls:
	var controls := OldCarControls.new()
	controls.has_driver = true
	controls.is_handbrake_pulled = false
	return controls


func _run_cabin(car: OldCar, controls: OldCarControls, seconds: float) -> void:
	var cabin := car.get_node("Cabin") as OldCarCabin
	var delta := 1.0 / 60.0
	for frame: int in roundi(seconds / delta):
		cabin.update(controls, delta)
