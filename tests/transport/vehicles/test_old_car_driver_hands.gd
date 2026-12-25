extends TestCase

const CAR_SCENE := preload("res://contexts/transport/vehicles/old_car/old_car.tscn")
const RIM_TUBE_RADIUS := 0.0125
const FINGER_FLESH := 0.004
const FARTHEST_FROM_RIM := 0.05
const SAMPLES_PER_BONE := 5
const TURNS: Array[float] = [-0.8, 0.0, 0.8]


func test_no_finger_goes_through_the_steering_wheel() -> void:
	var car := _parked_car()
	for turn: float in TURNS:
		_hold_the_wheel(car, turn)
		for side: int in ArmSide.BOTH:
			for finger_name: String in ArmBones.FINGER_NAMES:
				var distance := _closest_to_rim(car, finger_name, side)
				var message := (
					"%s da mao %d a %.1f mm do aro" % [finger_name, side, distance * 1000.0]
				)
				assert_true(distance > RIM_TUBE_RADIUS + FINGER_FLESH, message + " nao atravessa")
				assert_true(distance < FARTHEST_FROM_RIM, message + " segura")


func _parked_car() -> OldCar:
	var car := CAR_SCENE.instantiate() as OldCar
	car.freeze = true
	spawn(car)
	car.process_mode = Node.PROCESS_MODE_DISABLED
	return car


func _hold_the_wheel(car: OldCar, turn: float) -> void:
	var wheel := OldCarSteeringWheel.new()
	wheel.setup(car.get_node("Visual/Model") as Node3D)
	wheel.turn = turn
	var arms := car.get_node("Visual/DriverArms") as OldCarDriverArms
	var left_pose := OldCarDriverHands.on_steering_wheel(ArmSide.LEFT, wheel)
	var right_pose := OldCarDriverHands.on_steering_wheel(ArmSide.RIGHT, wheel)
	arms.update(left_pose, right_pose, 1.0)


func _closest_to_rim(car: OldCar, finger_name: String, side: int) -> float:
	var skeleton := car.get_node("Visual/DriverArms/Model/Esqueleto/Skeleton3D") as Skeleton3D
	var wheel := car.get_node("Visual/Model/Volante") as Node3D
	var to_wheel := wheel.global_transform.affine_inverse() * skeleton.global_transform
	var closest := INF
	for joint: int in range(1, ArmBones.JOINT_COUNT):
		var joint_start := _joint_place(skeleton, finger_name, joint, side)
		var joint_end := _joint_place(skeleton, finger_name, joint + 1, side)
		for sample: int in SAMPLES_PER_BONE + 1:
			var share := float(sample) / float(SAMPLES_PER_BONE)
			var place := to_wheel * joint_start.lerp(joint_end, share)
			var from_ring := Vector2(place.x, place.z).length() - OldCarSteeringWheel.RIM_RADIUS
			closest = minf(closest, Vector2(from_ring, place.y).length())
	return closest


func _joint_place(skeleton: Skeleton3D, finger_name: String, joint: int, side: int) -> Vector3:
	var bone := skeleton.find_bone(finger_name + str(joint) + ArmBones.SUFFIXES[side])
	return skeleton.get_bone_global_pose(bone).origin
