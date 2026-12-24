extends TestCase

const FRAME := 1.0 / 60.0
const START := Vector3(0.1, 1.43, 1.9)
const FASTEST_SWING := 16.0
const HEAD_RADIUS := 0.55
const HEAD_HEIGHT := 3.15


func test_neck_path_has_no_jumps_in_any_throw() -> void:
	for throw: PlayerCaptivity.Throw in PlayerCaptivity.Throw.values():
		var style := HunterThrowStyle.of(throw)
		var previous := HunterGrabMoves.neck_place(style, 0.0, START)
		assert_true(previous.is_equal_approx(START), "comeca onde o pescoco esta")
		var time := FRAME
		while time <= HunterGrabMoves.WHIP_END:
			var place := HunterGrabMoves.neck_place(style, time, START)
			var speed := previous.distance_to(place) / FRAME
			assert_true(speed < FASTEST_SWING, "jeito %d sem salto aos %.2f s" % [throw, time])
			previous = place
			time += FRAME


func test_overhead_throw_goes_high_then_behind_the_shoulder_then_ahead() -> void:
	var style := HunterThrowStyle.of(PlayerCaptivity.Throw.BACKWARD)
	var high := HunterGrabMoves.neck_place(style, HunterGrabMoves.LIFT_END, START)
	var loaded := HunterGrabMoves.neck_place(style, HunterGrabMoves.LOAD_END, START)
	var released := HunterGrabMoves.neck_place(style, HunterGrabMoves.WHIP_END, START)
	assert_true(high.y > HEAD_HEIGHT, "ergue acima da cabeca")
	assert_true(loaded.z < 0.0, "arma atras do ombro")
	assert_true(loaded.x > 0.0, "do lado do braco direito")
	assert_true(released.z > 1.0, "solta na frente")
	assert_true(released.y > HEAD_HEIGHT, "solta no alto")


func test_neck_never_crosses_the_hunter_head() -> void:
	for throw: PlayerCaptivity.Throw in PlayerCaptivity.Throw.values():
		var style := HunterThrowStyle.of(throw)
		var time := HunterGrabMoves.LIFT_END
		while time <= HunterGrabMoves.WHIP_END:
			var place := HunterGrabMoves.neck_place(style, time, START)
			var distance := Vector2(place.x, place.z).length()
			assert_true(distance > HEAD_RADIUS, "jeito %d longe da cabeca" % throw)
			time += FRAME


func test_player_looks_where_each_throw_sends_the_view() -> void:
	var end := HunterGrabMoves.WHIP_END
	var views := {}
	for throw: PlayerCaptivity.Throw in PlayerCaptivity.Throw.values():
		var style := HunterThrowStyle.of(throw)
		var eyes := HunterGrabMoves.neck_place(style, end, START)
		views[throw] = eyes.direction_to(HunterGrabMoves.look_place(style, end, eyes))
	var forward: Vector3 = views[PlayerCaptivity.Throw.FORWARD]
	var backward: Vector3 = views[PlayerCaptivity.Throw.BACKWARD]
	var left: Vector3 = views[PlayerCaptivity.Throw.LEFT]
	var right: Vector3 = views[PlayerCaptivity.Throw.RIGHT]
	assert_true(forward.z > 0.8, "de frente ve para onde vai cair")
	assert_true(backward.z < -0.8, "de costas ve o Hunter ficar para tras")
	assert_true(left.x > 0.9, "voa para a esquerda olhando de lado")
	assert_true(right.x < -0.9, "voa para a direita olhando de lado")


func test_body_returns_to_rest_at_the_end() -> void:
	var end := HunterGrabMoves.RECOVER_END
	for throw: PlayerCaptivity.Throw in PlayerCaptivity.Throw.values():
		var style := HunterThrowStyle.of(throw)
		var torso: Array[Array] = [
			style.chest_yaws, style.chest_pitches, style.chest_rolls, style.hip_drops
		]
		for values: Array[float] in torso:
			assert_eq(values.size(), HunterGrabBody.TORSO_MOMENTS.size(), "um valor por marco")
			assert_near(HunterGrabBody.torso_value(values, end), 0.0, 0.001, "tronco em repouso")
	assert_near(HunterGrabBody.empty_hand_weight(end), 0.0, 0.001, "braco solto")
	assert_near(HunterGrabBody.other_hand_weight(end), 0.0, 0.001, "outro braco solto")
	assert_near(HunterGrabBody.finger_curl(end), 0.0, 0.001, "mao aberta")


func test_short_path_gives_a_weaker_throw() -> void:
	var open_speed := HunterThrowPath.speed_for(HunterThrowPath.LONGEST_REACH)
	var short_speed := HunterThrowPath.speed_for(HunterThrowPath.ENOUGH_REACH * 0.5)
	assert_near(open_speed, HunterThrowPath.THROW_SPEED, 0.001, "forca total no aberto")
	assert_near(short_speed, HunterThrowPath.THROW_SPEED * 0.5, 0.001, "metade do espaco")


func test_reach_grows_in_the_windup_and_withdraws_after_a_miss() -> void:
	var windup := EntityBrain.WINDUP
	assert_near(EntityContactRunner.reach_share(0.0), 0.0, 0.001, "braco solto")
	assert_near(EntityContactRunner.reach_share(windup), 1.0, 0.001, "braco esticado")
	var missed := windup + EntityBrain.RECOVERY
	assert_near(EntityContactRunner.reach_share(missed), 0.0, 0.001, "recolhe ao errar")


func test_cannot_touch_nobody_or_someone_hidden_or_already_captive() -> void:
	assert_true(not EntityContactRunner.can_touch(null), "sem jogador")
	var rig := PlayerRig.new()
	spawn(rig)
	assert_true(not EntityContactRunner.can_touch(rig), "jogador sem corpo")
	rig.body = CharacterBody3D.new()
	spawn(rig.body)
	rig.camera = Camera3D.new()
	spawn(rig.camera)
	assert_true(EntityContactRunner.can_touch(rig), "jogador livre")
	rig.body.visible = false
	assert_true(not EntityContactRunner.can_touch(rig), "jogador dentro do carro")
	rig.body.visible = true
	rig.captivity.hit_the_ground()
	assert_true(not EntityContactRunner.can_touch(rig), "jogador caido")


func test_rest_cancels_the_strike_and_only_matters_while_hunting() -> void:
	var brain := EntityBrain.new()
	brain.rest(2.0)
	assert_near(brain.rest_time, 0.0, 0.001, "sumido nao descansa")
	brain.mode = EntityState.Mode.ATTACK
	brain.attack_time = 0.2
	brain.triggered_attack_strike = true
	brain.rest(2.0)
	assert_true(brain.attack_time < 0.0, "interrompe o bote")
	assert_true(not brain.triggered_attack_strike, "nao bate em quem esta caido")
	var random := RandomNumberGenerator.new()
	brain.advance(1.0, 1.5, true, random)
	assert_true(brain.attack_time < 0.0, "nao ataca enquanto descansa")


func test_fingers_close_around_the_palm_side() -> void:
	var gripping := HunterGrip.gripping_hand(Vector3(0.3, 0.6, -1.0))
	assert_near(
		gripping.determinant(),
		Basis(HunterGrip.THUMB, HunterGrip.FINGERS, HunterGrip.PALM).determinant(),
		0.01,
		"mao direita continua direita"
	)
	assert_true(absf(gripping.y.y) < 0.5, "dedos em volta do pescoco, quase deitados")
	assert_true(gripping.x.y > 0.8, "polegar para cima")
