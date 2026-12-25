extends TestCase

const OLD_CAR_SCENE := "res://contexts/transport/vehicles/old_car/old_car.tscn"
const PLAYER_SCENE := "res://contexts/characters/player/player.tscn"
const PLAYER_RADIUS := 0.4
const TOLERANCE := 0.001


func test_o_carro_velho_e_um_carro_com_cambio_manual_e_sem_painel_flutuante() -> void:
	var car := _spawn_car()
	var engine := car.get_node("Engine") as CarEngine
	assert_true(car is Car, "usa a fisica do carro que ja existe")
	assert_true(engine.manual, "comeca no cambio manual")
	car.seat_driver(_spawn_player())
	var speedometer := car.get_node("Speedometer") as CanvasLayer
	assert_true(not speedometer.visible, "o painel do carro e o unico velocimetro")


func test_o_gol_continua_no_automatico_e_com_velocimetro() -> void:
	var car := (
		(load("res://contexts/transport/vehicles/car.tscn") as PackedScene).instantiate() as Car
	)
	spawn(car)
	var engine := car.get_node("Engine") as CarEngine
	assert_true(not engine.manual, "o Gol comeca no automatico")
	assert_true(car.shows_speedometer, "o Gol mostra o velocimetro")


func test_sentar_usa_a_camera_dos_olhos_do_motorista() -> void:
	var car := _spawn_car()
	var player := _spawn_player()
	car.seat_driver(player)
	var camera := car.get_node("Camera") as Camera3D
	assert_true(car.has_driver(), "o carro tem motorista")
	assert_true(camera.current, "a camera do motorista esta ligada")
	assert_near(camera.fov, 65.0, TOLERANCE, "campo de visao")
	assert_near(camera.near, 0.05, TOLERANCE, "corte de perto")
	assert_true(not player.body.visible, "o corpo do jogador some")
	assert_true(not car.parking_brake_engaged, "o freio de estacionamento solta")


func test_a_cabeca_do_motorista_tem_limite() -> void:
	var car := _spawn_car()
	car.seat_driver(_spawn_player())
	var camera := car.get_node("Camera") as OldCarCamera
	camera.add_look(Vector2(100000.0, 100000.0))
	assert_near(camera.rotation.y, -OldCarCamera.LARGEST_HEAD_YAW, 0.01, "limite para o lado")
	assert_near(camera.rotation.x, OldCarCamera.LOWEST_HEAD_PITCH, 0.01, "limite para baixo")


func test_e_nao_faz_nada_quando_o_motorista_nao_pode_sair() -> void:
	var car := _spawn_car()
	car.seat_driver(_spawn_player())
	car.driver_has_control = false
	car._unhandled_input(_door_key())
	assert_true(car.has_driver(), "continua sentado")
	car.driver_has_control = true
	car._unhandled_input(_door_key())
	assert_true(car.is_stepping_out(), "agora comeca a sair")
	await car.driver_left
	await tree.process_frame
	assert_true(not car.has_driver(), "terminou de sair")


func test_sair_abre_a_porta_e_fecha_depois() -> void:
	var car := _spawn_car()
	var player := _spawn_player()
	var camera := car.get_node("Camera") as OldCarCamera
	var seat_place := camera.position
	car.seat_driver(player)
	car.step_out()
	await car.door_opened
	await tree.create_timer(OldCarExitPath.DOOR_END).timeout
	var door := _part(car, OldCarDoor.DOOR_NAME)
	var window := _part(car, OldCarDoor.WINDOW_NAME)
	assert_near(door.rotation.y, -OldCarDoor.OPEN_ANGLE, 0.01, "a porta abre")
	assert_near(window.rotation.y, door.rotation.y, 0.001, "o vidro vai junto")
	await car.driver_left
	await tree.process_frame
	assert_true(player.camera.current, "a visao volta para o jogador")
	assert_near(camera.position.distance_to(seat_place), 0.0, 0.001, "a camera volta ao banco")
	assert_true(not car.input.from_keyboard, "o comando volta como estava")
	await tree.create_timer(OldCarDoor.CLOSING_SECONDS + 0.2).timeout
	assert_near(door.rotation.y, 0.0, 0.01, "a porta fecha")


func test_a_visao_nao_pula_quando_o_jogador_fica_de_pe() -> void:
	var car := _spawn_car()
	var player := _spawn_player()
	var camera := car.get_node("Camera") as OldCarCamera
	car.seat_driver(player)
	car.step_out()
	var exit_walk: OldCarExit = car.get("_exit_walk")
	var last_view: Array[Transform3D] = []
	exit_walk.finished.disconnect(car.get("_finish_stepping_out") as Callable)
	exit_walk.finished.connect(func() -> void: last_view.append(camera.global_transform))
	await exit_walk.finished
	car.let_driver_out()
	var jump := last_view[0].origin.distance_to(player.camera.global_position)
	assert_near(jump, 0.0, 0.03, "os olhos ficam no mesmo lugar")
	await tree.process_frame


func test_quem_olha_o_motor_espera_ser_liberado() -> void:
	var car := _spawn_car()
	car.driver_watches_engine = true
	car.seat_driver(_spawn_player())
	car.step_out()
	await car.driver_watched_engine
	await tree.process_frame
	assert_true(car.has_driver(), "continua com o motorista ate liberar")
	car.let_driver_out()
	assert_true(not car.has_driver(), "liberado")


func test_deixar_sair_poe_o_jogador_de_pe_ao_lado_da_porta() -> void:
	var car := _spawn_car()
	car.global_transform = Transform3D(Basis(Vector3.UP, 0.8), Vector3(4.0, 0.0, -7.0))
	var player := _spawn_player()
	var places_when_left: Array[Vector3] = []
	car.driver_left.connect(func() -> void: places_when_left.append(player.body.global_position))
	car.let_driver_out()
	assert_eq(places_when_left.size(), 0, "sem motorista nao avisa nada")
	car.seat_driver(player)
	car.driver_has_control = false
	car.let_driver_out()
	assert_eq(places_when_left.size(), 1, "avisa uma vez")
	var expected := car.door_side_place().origin + Vector3.UP * OldCar.PLAYER_BODY_ABOVE_GROUND
	assert_near(places_when_left[0].distance_to(expected), 0.0, 0.01, "ja esta ao lado da porta")
	assert_true(player.body.visible, "o corpo volta")
	assert_true(car.parking_brake_engaged, "o carro fica freado")
	car.let_driver_out()
	assert_eq(places_when_left.size(), 1, "sair de novo nao faz nada")


func test_o_lugar_ao_lado_da_porta_fica_fora_da_colisao() -> void:
	var car := _spawn_car()
	var place := car.door_side_place().origin
	assert_true(place.x < 0.0, "o lugar fica do lado do motorista")
	for child: Node in car.get_children():
		var collision := child as CollisionShape3D
		if collision == null:
			continue
		var box := collision.shape as BoxShape3D
		var left_side := collision.position.x - box.size.x / 2.0
		assert_true(place.x + PLAYER_RADIUS < left_side, "cabe ao lado de %s" % collision.name)


func test_motor_sem_forca_morre() -> void:
	var car := _spawn_car()
	var engine := car.get_node("Engine") as CarEngine
	engine.update(1.0, 5.0, 0.1)
	var full_force := engine.drive_force()
	assert_true(full_force > 0.0, "com forca ele empurra")
	car.engine_power = 0.5
	assert_near(engine.drive_force(), full_force * 0.5, 0.1, "meia forca")
	car.engine_power = 0.0
	for tick: int in 60:
		engine.update(1.0, 5.0, 0.1)
	assert_eq(engine.drive_force(), 0.0, "sem forca nao empurra")
	assert_eq(engine.rpm, 0.0, "o giro cai a zero")


func test_a_fumaca_liga_e_desliga_pela_quantidade() -> void:
	var car := _spawn_car()
	assert_eq(_emitting_count(car), 0, "o carro comeca sem fumaca")
	car.set_smoke(0.1)
	assert_eq(_emitting_count(car), 1, "pouca fumaca usa so os fiapos")
	car.set_smoke(1.0)
	assert_eq(_emitting_count(car), 2, "fumaca cheia usa os fiapos e a coluna")
	car.set_smoke(0.0)
	assert_eq(_emitting_count(car), 0, "zero apaga a fumaca")


func test_os_farois_acendem_com_uma_sombra_no_maximo() -> void:
	var car := _spawn_car()
	assert_eq(_visible_lights(car).size(), 0, "o carro comeca de farol apagado")
	car.set_headlights(true)
	var lights := _visible_lights(car)
	var shadow_count := 0
	for light: Light3D in lights:
		if light.shadow_enabled:
			shadow_count += 1
	assert_eq(lights.size(), 4, "dois farois e duas lanternas acesos")
	assert_true(shadow_count <= 1, "no maximo uma luz projeta sombra")
	car.set_headlights(false)
	assert_eq(_visible_lights(car).size(), 0, "os farois apagam")


func test_l_acende_os_farois_so_com_motorista() -> void:
	var car := _spawn_car()
	var lights := car.get_node("Lights") as OldCarLights
	var key := InputEventKey.new()
	key.keycode = CarLights.TOGGLE_KEY
	key.pressed = true
	lights.handle_key(key)
	assert_eq(_visible_lights(car).size(), 0, "sem motorista o L nao faz nada")
	car.seat_driver(_spawn_player())
	lights.handle_key(key)
	assert_eq(_visible_lights(car).size(), 4, "com motorista o L acende")


func test_so_as_rodas_e_o_casco_simples_projetam_sombra() -> void:
	var car := _spawn_car()
	var casters: Array[String] = []
	for child: Node in car.get_node("Visual/Model").get_children():
		var part := child as GeometryInstance3D
		if part == null:
			continue
		if part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			casters.append(String(part.name))
	casters.sort()
	var expected: Array[String] = ["SombraCarro", "WheelBL", "WheelBR", "WheelFL", "WheelFR"]
	assert_eq(casters, expected, "pecas do interior nao fazem sombra nelas mesmas")


func test_o_capo_abre_e_fecha_quando_alguem_vai_dirigir() -> void:
	var car := _spawn_car()
	var hood := _part(car, OldCarHood.HOOD_NAME)
	car.open_hood()
	await tree.create_timer(OldCarHood.OPENING_SECONDS + 0.2).timeout
	var hood_front := hood.basis * Vector3.FORWARD
	assert_true(hood_front.y > 0.6, "a ponta da frente do capo sobe")
	car.seat_driver(_spawn_player())
	await tree.create_timer(OldCarHood.CLOSING_SECONDS + 0.2).timeout
	assert_near(hood.rotation.x, 0.0, 0.01, "o capo fecha para dirigir")


func _spawn_car() -> OldCar:
	var car := (load(OLD_CAR_SCENE) as PackedScene).instantiate() as OldCar
	car.input.from_keyboard = false
	spawn(car)
	return car


func _spawn_player() -> PlayerRig:
	var player := (load(PLAYER_SCENE) as PackedScene).instantiate() as Node3D
	spawn(player)
	return player.get_node("Rig") as PlayerRig


func _part(car: OldCar, part_name: String) -> Node3D:
	return car.get_node("Visual/Model").get_node(part_name) as Node3D


func _door_key() -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.pressed = true
	return key


func _emitting_count(car: OldCar) -> int:
	var count := 0
	for child: Node in car.get_children():
		var emitter := child as CPUParticles3D
		if emitter != null and emitter.emitting:
			count += 1
	return count


func _visible_lights(car: OldCar) -> Array[Light3D]:
	var lights: Array[Light3D] = []
	for child: Node in car.get_children():
		var light := child as Light3D
		if light != null and light.visible:
			lights.append(light)
	return lights
