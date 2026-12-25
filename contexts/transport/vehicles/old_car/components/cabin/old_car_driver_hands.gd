class_name OldCarDriverHands

const REST_ANGLE := deg_to_rad(84.0)
const FURTHEST_TURN := deg_to_rad(48.0)
const RIM_THICKNESS := 0.012
const RIM_TO_FINGER_CREASE := 0.028
const RIM_TILT_TO_DRIVER := 0.9
const KNOB_RADIUS := 0.026
const HANDBRAKE_RADIUS := 0.017
const RIM_THUMB_BEND := Vector3(-2.0, 40.0, 32.0)
const RIM_THUMB_ACROSS := 24.0
const RIM_INDEX_BEND := Vector3(62.0, 80.0, 38.0)
const RIM_MIDDLE_BEND := Vector3(68.0, 86.0, 42.0)
const RIM_RING_BEND := Vector3(56.0, 86.0, 38.0)
const RIM_PINKY_BEND := Vector3(24.0, 90.0, 14.0)
const KNOB_FINGER_BEND := Vector3(34.0, 52.0, 30.0)
const KNOB_THUMB_BEND := Vector3(6.0, 24.0, 26.0)
const HANDBRAKE_FINGER_BEND := Vector3(62.0, 86.0, 48.0)
const HANDBRAKE_THUMB_BEND := Vector3(6.0, 30.0, 34.0)
const RIM_ELBOW := Vector3(0.45, -1.0, 0.25)
const LEVER_ELBOW := Vector3(0.7, -0.6, 0.4)


static func on_steering_wheel(side: int, wheel: OldCarSteeringWheel) -> HandPose:
	var hand_turn := clampf(wheel.turn, -FURTHEST_TURN, FURTHEST_TURN)
	var angle := REST_ANGLE * ArmSide.sign_of(side) - hand_turn
	var outward := wheel.rim_direction(angle)
	var axis := wheel.toward_driver()
	var back_of_hand := (outward + axis * RIM_TILT_TO_DRIVER).normalized()
	var toward_fingers := (outward * RIM_TILT_TO_DRIVER - axis).normalized()
	var orientation := HandPose.palm_facing(toward_fingers, back_of_hand)
	var palm_on_rim := wheel.rim_point(angle) + back_of_hand * RIM_THICKNESS
	var place := palm_on_rim - toward_fingers * RIM_TO_FINGER_CREASE
	var elbow := ArmSide.mirrored(RIM_ELBOW, side)
	return HandPose.create(place, orientation, elbow, _fingers_around_rim())


static func on_gear_knob(knob: Vector3) -> HandPose:
	var back_of_hand := Vector3(0.12, 0.9, 0.35).normalized()
	var orientation := HandPose.palm_facing(Vector3(0.05, -0.3, -1.0), back_of_hand)
	var place := knob + back_of_hand * KNOB_RADIUS
	var fingers := _fingers(KNOB_FINGER_BEND, KNOB_THUMB_BEND)
	return HandPose.create(place, orientation, LEVER_ELBOW, fingers)


static func on_handbrake(grip: Transform3D) -> HandPose:
	var back_of_hand := grip.basis * Vector3(-0.25, 1.0, 0.1).normalized()
	var toward_fingers := grip.basis * Vector3(0.8, 0.1, -0.6)
	var orientation := HandPose.palm_facing(toward_fingers, back_of_hand)
	var place := grip.origin + back_of_hand * HANDBRAKE_RADIUS
	var fingers := _fingers(HANDBRAKE_FINGER_BEND, HANDBRAKE_THUMB_BEND)
	return HandPose.create(place, orientation, LEVER_ELBOW, fingers)


static func _fingers_around_rim() -> FingerPose:
	var fingers := FingerPose.new()
	fingers.with_finger(FingerPose.Finger.THUMB, RIM_THUMB_BEND)
	fingers.with_finger(FingerPose.Finger.INDEX, RIM_INDEX_BEND)
	fingers.with_finger(FingerPose.Finger.MIDDLE, RIM_MIDDLE_BEND)
	fingers.with_finger(FingerPose.Finger.RING, RIM_RING_BEND)
	fingers.with_finger(FingerPose.Finger.PINKY, RIM_PINKY_BEND)
	fingers.thumb_across = RIM_THUMB_ACROSS
	return fingers


static func _fingers(finger_bend: Vector3, thumb_bend: Vector3) -> FingerPose:
	var fingers := FingerPose.new()
	fingers.with_all_fingers(finger_bend)
	fingers.with_finger(FingerPose.Finger.THUMB, thumb_bend)
	return fingers
