extends TestCase

const OLD_CAR_SCENE := "res://contexts/transport/vehicles/old_car/old_car.tscn"
const TRACK_SCENE := "res://tests/transport/vehicles/track/car_track.tscn"
const KMH := CarTelemetryFrame.KMH_PER_METER_PER_SECOND
const SHIFT_UP_RPM := 4300.0

var _car: OldCar


func test_quem_nunca_troca_de_marcha_anda_devagar() -> void:
	await _start()
	_car.input.throttle = 1.0
	await _run(420)
	var speed_kmh := _car.linear_velocity.length() * KMH
	print("so na primeira: %.0f km/h" % speed_kmh)
	assert_true(speed_kmh > 25.0, "a primeira ainda leva o carro")
	assert_true(speed_kmh < 60.0, "mas o giro acaba na primeira")


func test_trocando_marcha_chega_perto_de_noventa() -> void:
	await _start()
	_car.input.throttle = 1.0
	var engine := _car.get_node("Engine") as CarEngine
	var top_speed := 0.0
	for tick: int in 2400:
		_car.input.shift_up_pressed = engine.rpm > SHIFT_UP_RPM
		await tree.physics_frame
		_car.global_position.z = 0.0
		top_speed = maxf(top_speed, _car.linear_velocity.length() * KMH)
	print("velocidade maxima: %.0f km/h, marcha %d" % [top_speed, engine.gear])
	assert_true(top_speed > 80.0, "passa de 80 km/h")
	assert_true(top_speed < 100.0, "nao passa de 100 km/h")


func test_motor_morto_nao_sai_do_lugar_e_o_carro_embalado_para_no_freio() -> void:
	await _start()
	_car.engine_power = 0.0
	_car.input.throttle = 1.0
	await _run(120)
	assert_true(_car.linear_velocity.length() < 0.2, "sem motor nao anda")
	_car.linear_velocity = -_car.global_basis.z * 12.0
	_car.input.throttle = -1.0
	await _run(180)
	assert_true(_car.linear_velocity.length() < 0.5, "o freio funciona sem motor")


func test_fica_na_altura_do_modelo_e_faz_curva_sem_capotar() -> void:
	await _start()
	var resting_height := _car.global_position.y
	print("altura parado: %.3f m" % resting_height)
	assert_near(resting_height, 0.0, 0.04, "parado, a origem fica no chao")
	_car.linear_velocity = -_car.global_basis.z * 15.0
	_car.input.steering = 1.0
	var worst_tilt := 0.0
	for tick: int in 150:
		await tree.physics_frame
		worst_tilt = maxf(worst_tilt, _car.global_basis.y.angle_to(Vector3.UP))
	print("inclinacao na curva: %.1f graus" % rad_to_deg(worst_tilt))
	assert_true(worst_tilt < deg_to_rad(12.0), "inclina sem capotar")
	assert_true(_car.global_basis.z.x > 0.3, "virou para a esquerda")


func _start() -> void:
	var track := (load(TRACK_SCENE) as PackedScene).instantiate()
	var gol := track.get_node("Car")
	track.remove_child(gol)
	gol.free()
	_car = (load(OLD_CAR_SCENE) as PackedScene).instantiate() as OldCar
	_car.input.from_keyboard = false
	_car.parking_brake_engaged = false
	track.add_child(_car)
	spawn(track)
	await _run(90)


func _run(ticks: int) -> void:
	for tick: int in ticks:
		await tree.physics_frame
