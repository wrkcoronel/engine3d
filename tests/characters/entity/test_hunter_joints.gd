extends TestCase

const HunterMotion := preload(
	"res://contexts/characters/entity/components/visual/hunter_animation.gd"
)
const HUNTER := preload("res://contexts/characters/entity/models/hunter/hunter.glb")
const FRAME := 1.0 / 60.0
const WALK_SPEED := 3.2
const RUN_SPEED := 7.4
const TOLERANCE := deg_to_rad(1.0)


func test_every_joint_stays_within_its_limits() -> void:
	var hunter := await _spawn_hunter()
	for speed: float in [0.0, WALK_SPEED, RUN_SPEED, 0.0]:
		for _frame: int in 150:
			hunter.advance(speed, 1.2)
			_check_limits(hunter.rig, hunter.motion.facing)
	for kind: int in HunterMotion.Attack.size():
		hunter.motion.attack_kind = kind as HunterMotion.Attack
		for frame: int in 75:
			hunter.motion.attack_time = frame * FRAME
			hunter.advance(0.0)
			_check_limits(hunter.rig, hunter.motion.facing)
		hunter.motion.attack_time = -1.0


func test_leftover_elbow_rotation_is_erased() -> void:
	var hunter := await _spawn_hunter()
	hunter.advance(WALK_SPEED)
	for elbow: Node3D in hunter.rig.elbows:
		elbow.quaternion = Quaternion(Vector3(1.0, 1.0, 1.0).normalized(), 2.0)
	hunter.motion.get("_stutter").call("reset")
	hunter.advance(WALK_SPEED)
	for elbow: Node3D in hunter.rig.elbows:
		assert_near(_sideways_bend(elbow), 0.0, .001, "o cotovelo so dobra no proprio eixo")


func test_arms_walk_the_same_after_a_contact() -> void:
	await _check_arms_after(_hold_someone)


func test_arms_walk_the_same_after_running_on_all_fours() -> void:
	await _check_arms_after(_run_on_all_fours)


func test_feet_never_jump_when_the_run_stops() -> void:
	var hunter := await _spawn_hunter()
	var longest_jump := 0.0
	for frame: int in 700:
		var is_running := frame % 175 < 130
		var before := _ankles_in_model(hunter.rig)
		hunter.accelerate_to(RUN_SPEED if is_running else 0.0)
		var after := _ankles_in_model(hunter.rig)
		if frame < 5:
			continue
		for index: int in after.size():
			longest_jump = maxf(longest_jump, before[index].distance_to(after[index]))
	assert_true(longest_jump < .35, "o pe nao salta para o lugar (%.2f m)" % longest_jump)


func test_feet_face_forward_on_a_new_place() -> void:
	var hunter := await _spawn_hunter()
	hunter.motion.facing = PI
	hunter.motion.reset_pose()
	hunter.advance(0.0)
	for index: int in hunter.rig.ankles.size():
		var turn := _foot_turn(hunter.rig, index, PI)
		assert_near(turn, 0.0, .05, "surge com os pes virados para a frente")


func test_neck_turns_no_further_than_the_chest_allows() -> void:
	var hunter := await _spawn_hunter()
	var target := Node3D.new()
	spawn(target)
	target.global_position = Vector3(8.0, 1.6, 1.0)
	hunter.motion.look_target = target
	var contact := EntityContact.new()
	contact.chest_yaw = 1.2
	hunter.motion.contact = contact
	for _frame: int in 90:
		hunter.advance(0.0)
	var chest_yaw := _yaw_of(hunter.rig.torso.basis)
	var head_yaw := _yaw_of(hunter.rig.head.basis)
	var turn := absf(angle_difference(chest_yaw, head_yaw))
	assert_true(turn <= HunterJointLimits.NECK_TURN + .1, "o pescoco respeita o limite")


func test_elbow_bend_reaches_the_wanted_distance() -> void:
	var upper := Vector3(.17, -.67, -.02)
	var lower := Vector3(.11, -.76, -.05)
	for distance: float in [.7, 1.0, 1.3]:
		var bend := HunterJointLimits.elbow_bend_for(upper, lower, distance)
		var reach := HunterJointLimits.arm_reach(upper, lower, bend)
		assert_near(reach, distance, .001, "o cotovelo abre o quanto a mao pede")
	var folded := HunterJointLimits.elbow_bend_for(upper, lower, .1)
	assert_near(folded, HunterJointLimits.TIGHTEST_ELBOW, .001, "perto demais, a mao cede")


func _check_arms_after(disturb: Callable) -> void:
	var calm := await _spawn_hunter()
	var disturbed := await _spawn_hunter()
	disturb.call(disturbed)
	for _frame: int in 240:
		calm.advance(WALK_SPEED)
		disturbed.advance(WALK_SPEED)
	var calm_gait := calm.motion.get("_gait") as HunterGait
	var disturbed_gait := disturbed.motion.get("_gait") as HunterGait
	disturbed_gait.phase = calm_gait.phase
	calm.advance(WALK_SPEED)
	disturbed.advance(WALK_SPEED)
	for index: int in calm.rig.arms.size():
		_check_same_turn(calm.rig.arms[index], disturbed.rig.arms[index], "ombro")
		_check_same_turn(calm.rig.elbows[index], disturbed.rig.elbows[index], "cotovelo")
		_check_same_turn(calm.rig.wrists[index], disturbed.rig.wrists[index], "pulso")


func _check_same_turn(expected: Node3D, actual: Node3D, joint: String) -> void:
	var difference := expected.quaternion.angle_to(actual.quaternion)
	assert_near(difference, 0.0, .02, "%s volta ao normal" % joint)


func _hold_someone(hunter: WalkingHunter) -> void:
	var contact := EntityContact.new()
	contact.hand_weight = 1.0
	contact.hand_turn = 1.0
	contact.other_hand_weight = 1.0
	hunter.motion.contact = contact
	for _frame: int in 60:
		var place := hunter.body.global_position
		contact.hand_target = place + Vector3(.3, 2.9, -1.0)
		contact.other_hand_target = place + Vector3(-.2, 2.2, -.5)
		hunter.advance(0.0)
	hunter.motion.contact = null


func _run_on_all_fours(hunter: WalkingHunter) -> void:
	for _frame: int in 120:
		hunter.advance(RUN_SPEED)


func _check_limits(rig: HunterRig, facing: float) -> void:
	for index: int in rig.arms.size():
		var elbow := rig.elbows[index]
		var bend := elbow.rotation.x
		assert_true(bend >= -TOLERANCE, "o cotovelo nao dobra para tras")
		var is_possible := bend <= HunterJointLimits.TIGHTEST_ELBOW + TOLERANCE
		assert_true(is_possible, "o antebraco nao entra no braco")
		assert_near(_sideways_bend(elbow), 0.0, .001, "o cotovelo nao dobra de lado")
		var wrist_turn := Quaternion.IDENTITY.angle_to(rig.wrists[index].quaternion)
		assert_true(wrist_turn <= HunterJointLimits.WRIST_BEND + TOLERANCE, "pulso no limite")
		var foot_turn := absf(_foot_turn(rig, index, facing))
		assert_true(foot_turn <= HunterJointLimits.FOOT_TURN + .1, "pe virado para a frente")


func _sideways_bend(elbow: Node3D) -> float:
	var hinge := elbow.basis.orthonormalized() * Vector3.RIGHT
	return hinge.angle_to(Vector3.RIGHT)


func _foot_turn(rig: HunterRig, index: int, facing: float) -> float:
	var toes := rig.ankles[index].global_basis * Vector3.FORWARD
	return angle_difference(facing, atan2(-toes.x, -toes.z))


func _yaw_of(basis: Basis) -> float:
	return atan2(basis.z.x, basis.z.z)


func _ankles_in_model(rig: HunterRig) -> Array[Vector3]:
	var to_model := rig.model.global_transform.affine_inverse()
	var places: Array[Vector3] = []
	for ankle: Node3D in rig.ankles:
		places.append(to_model * ankle.global_position)
	return places


func _spawn_hunter() -> WalkingHunter:
	var ground := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(400.0, 1.0, 400.0)
	collision.shape = slab
	collision.position.y = -.5
	ground.add_child(collision)
	spawn(ground)
	var body := CharacterBody3D.new()
	var model := HUNTER.instantiate() as Node3D
	model.name = "Visual"
	body.add_child(model)
	spawn(body)
	await tree.physics_frame
	await tree.physics_frame
	return WalkingHunter.new(body)


class WalkingHunter:
	const ACCELERATION := 7.0

	var body: CharacterBody3D
	var motion: HunterMotion
	var rig: HunterRig
	var speed := 0.0

	func _init(hunter: CharacterBody3D) -> void:
		body = hunter
		motion = HunterMotion.new(body, null, [body.get_rid()] as Array[RID])
		rig = motion.get("_rig") as HunterRig

	func accelerate_to(wanted_speed: float) -> void:
		var rate := ACCELERATION if wanted_speed > speed else ACCELERATION * 2.0
		advance(move_toward(speed, wanted_speed, rate * FRAME))

	func advance(new_speed: float, turn_speed: float = 0.0) -> void:
		speed = new_speed
		motion.facing += turn_speed * FRAME
		body.velocity = -Basis(Vector3.UP, motion.facing).z * speed
		body.global_position += body.velocity * FRAME
		motion.update(FRAME, speed)
