extends TestCase

const ARMS_SCENE := preload("res://contexts/characters/player/arms/player_arms.tscn")
const FIELD_OF_VIEW := 65.0
const SLEEVE_END_RADIUS := 0.07
const SUFFIXES: Array[String] = ["_E", "_D"]
const FOUR_FINGERS: Array[String] = ["Indicador", "Medio", "Anelar", "Minimo"]


func test_each_thumb_is_on_the_correct_side_of_the_hand() -> void:
	var skeleton := _spawn_skeleton()
	for side: int in ArmSide.BOTH:
		var hand := _rest(skeleton, "Mao", side)
		var knuckle := _rest(skeleton, "Medio1", side)
		var thumb := _rest(skeleton, "Polegar3", side)
		var toward_fingers := hand.origin.direction_to(knuckle.origin)
		var toward_palm := -hand.basis.z
		var toward_thumb := (thumb.origin - hand.origin).slide(toward_fingers)
		var handedness := toward_fingers.cross(toward_palm).dot(toward_thumb)
		var is_correct := signf(handedness) == ArmSide.sign_of(side)
		assert_true(is_correct, "polegar do lado certo na mao %s" % SUFFIXES[side])


func test_fingers_close_toward_the_palm() -> void:
	var skeleton := _spawn_skeleton()
	for side: int in ArmSide.BOTH:
		var bones := ArmBones.new(skeleton, side)
		var reach := ArmReach.toward(Vector3.ZERO, Vector3(0.0, 0.0, -0.4), Vector3.DOWN)
		bones.apply(reach, Basis.IDENTITY, FingerPose.curled(0.0))
		var open_tips := _fingertips(skeleton, side)
		bones.apply(reach, Basis.IDENTITY, FingerPose.curled(0.5))
		var closed_tips := _fingertips(skeleton, side)
		for finger: int in FOUR_FINGERS.size():
			var moved := closed_tips[finger] - open_tips[finger]
			assert_true(moved.y < -0.02, "%s%s fecha para a palma" % [FOUR_FINGERS[finger], side])


func test_index_finger_bends_alone() -> void:
	var skeleton := _spawn_skeleton()
	var bones := ArmBones.new(skeleton, ArmSide.RIGHT)
	var reach := ArmReach.toward(Vector3.ZERO, Vector3(0.0, 0.0, -0.4), Vector3.DOWN)
	bones.apply(reach, Basis.IDENTITY, FingerPose.curled(0.5))
	var before := _fingertips(skeleton, ArmSide.RIGHT)
	var pointing := FingerPose.curled(0.5).with_finger(FingerPose.Finger.INDEX, Vector3.ZERO)
	bones.apply(reach, Basis.IDENTITY, pointing)
	var after := _fingertips(skeleton, ArmSide.RIGHT)
	assert_true(before[0].distance_to(after[0]) > 0.03, "o indicador estica")
	assert_near(before[1].distance_to(after[1]), 0.0, 0.0001, "o medio nao acompanha")


func test_arm_reaches_the_target_without_stretching() -> void:
	var target := Vector3(0.1, -0.2, -0.35)
	var reach := ArmReach.toward(Vector3.ZERO, target, Vector3.DOWN)
	assert_near(reach.wrist.distance_to(target), 0.0, 0.001, "pulso chega ao alvo")
	_assert_bone_lengths(reach)
	assert_true(reach.elbow.y < target.y * 0.5, "cotovelo aponta para onde foi pedido")


func test_forearm_twist_continues_past_half_a_turn() -> void:
	var skeleton := _spawn_skeleton()
	var bones := ArmBones.new(skeleton, ArmSide.RIGHT)
	var reach := ArmReach.toward(Vector3.ZERO, Vector3(0.0, 0.0, -0.4), Vector3.DOWN)
	var forearm := skeleton.find_bone("Antebraco_D")
	var sharpest := 0.0
	bones.apply(reach, Basis.IDENTITY, FingerPose.new())
	for step: int in 73:
		var before := skeleton.get_bone_global_pose(forearm).basis.get_rotation_quaternion()
		var palm := Basis(Vector3.FORWARD, deg_to_rad(step * 5.0))
		bones.apply(reach, palm, FingerPose.new())
		var after := skeleton.get_bone_global_pose(forearm).basis.get_rotation_quaternion()
		sharpest = maxf(sharpest, rad_to_deg(before.angle_to(after)))
	assert_true(sharpest < 6.0, "maior giro do antebraco %.0f graus" % sharpest)


func test_far_target_moves_the_shoulder_but_never_stretches_the_arm() -> void:
	var reach := ArmReach.toward(Vector3.ZERO, Vector3(0.0, 0.0, -5.0), Vector3.DOWN)
	_assert_bone_lengths(reach)
	var shoulder_shift := reach.shoulder.length()
	assert_near(shoulder_shift, ArmReach.SHOULDER_GIVE, 0.001, "ombro cede so ate o limite")


func test_cut_of_the_shoulder_never_enters_the_frame() -> void:
	var half_view := deg_to_rad(FIELD_OF_VIEW * 0.5)
	var outside_bottom_edge := Vector3(0.0, -cos(half_view), sin(half_view))
	for side: int in ArmSide.BOTH:
		var below_the_frame := ArmReach.shoulder_in_view(side).dot(outside_bottom_edge)
		var worst_case := below_the_frame - ArmReach.SHOULDER_GIVE
		assert_true(worst_case > SLEEVE_END_RADIUS, "ombro %d fora do quadro" % side)


func test_palm_axes_follow_the_convention() -> void:
	var palm := HandPose.palm_facing(Vector3.RIGHT, Vector3.UP)
	assert_near((-palm.z).distance_to(Vector3.RIGHT), 0.0, 0.001, "-Z aponta para os dedos")
	assert_near(palm.y.distance_to(Vector3.UP), 0.0, 0.001, "Y sai pelo dorso")
	assert_near(palm.determinant(), 1.0, 0.001, "sem espelhar")


func _assert_bone_lengths(reach: ArmReach) -> void:
	var upper := reach.shoulder.distance_to(reach.elbow)
	var lower := reach.elbow.distance_to(reach.wrist)
	assert_near(upper, ArmReach.UPPER_LENGTH, 0.001, "braco com o comprimento certo")
	assert_near(lower, ArmReach.LOWER_LENGTH, 0.001, "antebraco com o comprimento certo")


func _spawn_skeleton() -> Skeleton3D:
	var arms := ARMS_SCENE.instantiate() as PlayerArms
	spawn(arms)
	return arms.get_node(PlayerArms.SKELETON_PATH) as Skeleton3D


func _rest(skeleton: Skeleton3D, bone_name: String, side: int) -> Transform3D:
	return skeleton.get_bone_global_rest(skeleton.find_bone(bone_name + SUFFIXES[side]))


func _fingertips(skeleton: Skeleton3D, side: int) -> PackedVector3Array:
	var tips := PackedVector3Array()
	for finger: String in FOUR_FINGERS:
		var bone := skeleton.find_bone(finger + "3" + SUFFIXES[side])
		tips.append(skeleton.get_bone_global_pose(bone).origin)
	return tips
