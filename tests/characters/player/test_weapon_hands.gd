extends TestCase

const FIELDS_OF_VIEW: Array[float] = [65.0, 80.0]
const SLEEVE_END_RADIUS := 0.07
const FARTHEST_PALM := 0.75


func test_no_weapon_in_the_scene_leaves_the_hands_alone() -> void:
	var hands := WeaponHands.new()
	var context := HandPoseContext.new()
	context.tree = tree
	hands.update(context)
	for side: int in ArmSide.BOTH:
		assert_eq(hands.hands[side].weight, 0.0, "sem arma a mao %d nao tem peso" % side)


func test_published_hand_becomes_the_same_hand_pose() -> void:
	var held := HeldHand.new()
	held.palm.origin = Vector3(0.1, 0.2, 0.3)
	held.finger_bends[2] = Vector3(50.0, 60.0, 30.0)
	held.thumb_across = 12.0
	held.elbow_in_view = Vector3.DOWN
	held.weight = 0.7
	var view := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	var pose := WeaponHands.from_held(held, view)
	assert_eq(pose.palm.origin, held.palm.origin, "a palma nao muda de lugar")
	assert_eq(pose.fingers.bends[2], held.finger_bends[2], "os dedos sao os mesmos")
	assert_eq(pose.fingers.thumb_across, 12.0, "o polegar e o mesmo")
	assert_near(pose.weight, 0.7, 0.0001, "o peso e o mesmo")
	var elbow := view.basis * Vector3.DOWN
	assert_near(pose.elbow_direction.distance_to(elbow), 0.0, 0.001, "o cotovelo segue a camera")


func test_shoulder_moves_smoothly_with_the_distance() -> void:
	var last := _shift_at(ArmSide.RIGHT, 0.0)
	var largest_step := 0.0
	for step: int in 90:
		var shift := _shift_at(ArmSide.RIGHT, step * 0.01)
		largest_step = maxf(largest_step, shift.distance_to(last))
		last = shift
	assert_true(largest_step < 0.05, "maior passo do ombro %.3f m" % largest_step)


func test_far_hand_pulls_each_shoulder_to_the_same_front() -> void:
	for step: int in 3:
		var distance := 0.6 + step * 0.05
		var left := _shift_at(ArmSide.LEFT, distance)
		var right := _shift_at(ArmSide.RIGHT, distance)
		assert_near(left.x, -right.x, 0.0001, "os ombros sao espelhados")
		assert_near(left.z, right.z, 0.0001, "os dois vao para a mesma frente")


func test_cut_of_the_shifted_shoulder_stays_out_of_the_frame() -> void:
	for field_of_view: float in FIELDS_OF_VIEW:
		for side: int in ArmSide.BOTH:
			var closest := INF
			for step: int in 76:
				closest = minf(closest, _shoulder_clearance(side, step * 0.01, field_of_view))
			var message := "ombro %d a %.3f m da borda, fov %.0f" % [side, closest, field_of_view]
			assert_true(closest > SLEEVE_END_RADIUS, message)


func _shoulder_clearance(side: int, distance: float, field_of_view: float) -> float:
	var half_view := deg_to_rad(field_of_view * 0.5)
	var outside_bottom_edge := Vector3(0.0, -cos(half_view), sin(half_view))
	var shoulder := ArmReach.shoulder_in_view(side) + _shift_at(side, distance)
	var wrist := ArmReach.shoulder_in_view(side) + Vector3.FORWARD * distance
	var reach := ArmReach.toward(shoulder, wrist, Vector3.DOWN)
	return reach.shoulder.dot(outside_bottom_edge)


func _shift_at(side: int, distance: float) -> Vector3:
	var shoulder := ArmReach.shoulder_in_view(side)
	var palm := Transform3D.IDENTITY
	palm.origin = shoulder + Vector3.FORWARD * minf(distance, FARTHEST_PALM)
	palm.origin += ArmReach.PALM_FROM_WRIST
	return WeaponHands.shoulder_shift(side, palm, Transform3D.IDENTITY)
