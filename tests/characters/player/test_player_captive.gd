extends TestCase

const FRAME := 1.0 / 60.0
const PLAYER := preload("res://contexts/characters/player/player.tscn")
const BACK_ROLL_SHARE := 0.5
const LONGEST_WAIT := 400

var _rig: PlayerRig
var _head: Node3D


func test_held_player_follows_the_hand_and_faces_the_hunter() -> void:
	_spawn_player()
	var eyes := Vector3(0.5, 3.8, -0.4)
	var face := Vector3(0.5, 3.1, 1.6)
	for frame: int in 60:
		_rig.captivity.hold(eyes, face, 0.0)
		await tree.physics_frame
	assert_true(_head.global_position.distance_to(eyes) < 0.02, "olhos onde a mao segura")
	var toward_face := _rig.camera.global_position.direction_to(face)
	var view := -_rig.camera.global_basis.z
	assert_true(view.dot(toward_face) > 0.98, "olha para a cara dele")


func test_thrown_player_falls_lies_turns_over_and_gets_control_back() -> void:
	_spawn_player()
	var landings: Array[int] = [0]
	_rig.captivity.landed.connect(func() -> void: landings[0] += 1)
	_rig.captivity.hold(Vector3(0.0, 3.8, 0.0), Vector3(0.0, 3.0, -1.0), 1.0)
	await tree.physics_frame
	await tree.physics_frame
	_rig.captivity.throw_away(Vector3(0.0, 3.0, 6.0))
	var lowest_pitch := 0.0
	var seen_states: Array[PlayerCaptivity.State] = []
	for frame: int in LONGEST_WAIT:
		var state := _rig.captivity.state
		if not seen_states.has(state):
			seen_states.append(state)
		if state == PlayerCaptivity.State.FREE:
			break
		lowest_pitch = minf(lowest_pitch, _head.rotation.x)
		assert_true(_rig.captivity.progress <= 1.0, "progresso no limite")
		await tree.physics_frame
	var expected: Array[PlayerCaptivity.State] = [
		PlayerCaptivity.State.FLYING,
		PlayerCaptivity.State.DOWN,
		PlayerCaptivity.State.RISING,
		PlayerCaptivity.State.FREE,
	]
	assert_eq(seen_states, expected, "ordem da queda")
	assert_eq(landings[0], 1, "cai uma vez")
	assert_true(lowest_pitch < deg_to_rad(-45.0), "vira para o chao antes de levantar")
	assert_true(_rig.camera.position.is_zero_approx(), "camera no lugar")
	assert_true(_rig.camera.rotation.is_zero_approx(), "camera sem giro")
	assert_near(_head.rotation.x, 0.0, 0.01, "termina olhando para a frente")


func test_prone_camera_is_low_and_looks_at_the_ground() -> void:
	var view := CaptiveView.new()
	var head := Node3D.new()
	var camera := Camera3D.new()
	spawn(head)
	head.add_child(camera)
	var eye_height := 1.6
	head.position.y = eye_height
	view.start_fall(head, PlayerCaptivity.Landing.FACE_UP)
	view.get_up(head, BACK_ROLL_SHARE, BACK_ROLL_SHARE)
	view.apply(head, camera, 0.0, 0.0, FRAME)
	var height := camera.global_position.y
	assert_true(height > 0.3 and height < 0.45, "olhos perto do chao, veio %.2f" % height)
	assert_true(head.rotation.x < deg_to_rad(-45.0), "olhando para a mao no chao")
	assert_near(camera.rotation.z, 0.0, 0.01, "ja virou de brucos")


func test_throws_never_repeat_twice_in_a_row() -> void:
	var captivity := PlayerCaptivity.new()
	var previous := PlayerCaptivity.NO_THROW
	for grab: int in 60:
		var possible := captivity.possible_throws()
		assert_true(not possible.has(previous), "nao repete o jeito anterior")
		captivity.plan_throw(possible[0])
		previous = possible[0]


func test_each_throw_leads_to_its_own_landing() -> void:
	var captivity := PlayerCaptivity.new()
	var landings: Array[PlayerCaptivity.Landing] = []
	for throw: PlayerCaptivity.Throw in PlayerCaptivity.Throw.values():
		captivity.forced_throw = throw
		captivity.plan_throw(captivity.possible_throws()[0])
		assert_eq(captivity.throw_style, throw, "jeito forcado")
		assert_true(not landings.has(captivity.landing), "cada jeito tem a sua queda")
		landings.append(captivity.landing)
	captivity.plan_throw(PlayerCaptivity.Throw.FORWARD)
	assert_near(captivity.roll_share, 0.0, 0.001, "de brucos nao precisa virar")


func test_hitting_an_obstacle_changes_the_landing() -> void:
	var captivity := PlayerCaptivity.new()
	for throw: PlayerCaptivity.Throw in PlayerCaptivity.Throw.values():
		captivity.plan_throw(throw)
		var expected := captivity.landing
		captivity.hit_an_obstacle()
		assert_true(captivity.landing != expected, "a batida muda a queda")


func test_camera_never_jumps_while_getting_up_from_any_fall() -> void:
	for landing: PlayerCaptivity.Landing in PlayerCaptivity.Landing.values():
		var view := CaptiveView.new()
		var head := Node3D.new()
		var camera := Camera3D.new()
		spawn(head)
		head.add_child(camera)
		var captivity := PlayerCaptivity.new()
		captivity.plan_throw(
			PlayerCaptivity.LANDING_OF_THROW.find_key(landing) as PlayerCaptivity.Throw
		)
		view.start_fall(head, landing)
		view.collapse(head, 1.0)
		view.apply(head, camera, 0.0, 0.0, FRAME)
		var before := camera.global_transform
		for step: int in 101:
			view.get_up(head, step / 100.0, captivity.roll_share)
			view.apply(head, camera, 0.0, 0.0, FRAME)
			var turn := before.basis.get_rotation_quaternion().angle_to(
				camera.global_basis.get_rotation_quaternion()
			)
			var travel := before.origin.distance_to(camera.global_position)
			assert_true(turn < 0.16, "giro suave na queda %d, passo %d" % [landing, step])
			assert_true(travel < 0.1, "subida suave na queda %d, passo %d" % [landing, step])
			before = camera.global_transform
		assert_true(camera.position.is_zero_approx(), "termina em pe")


func test_look_turn_is_limited_when_grabbed_from_behind() -> void:
	var turn := CaptiveView.look_turn(0.0, PI, FRAME)
	assert_true(absf(turn) <= CaptiveView.FASTEST_LOOK_TURN * FRAME + 0.0001, "sem estalo")
	assert_near(CaptiveView.look_turn(1.0, 1.0, FRAME), 0.0, 0.0001, "parado no alvo")


func _spawn_player() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	spawn(ground)
	var player := PLAYER.instantiate() as CharacterBody3D
	player.position.y = 0.95
	spawn(player)
	_rig = player.get_node("Rig") as PlayerRig
	_head = player.get_node("Head") as Node3D
