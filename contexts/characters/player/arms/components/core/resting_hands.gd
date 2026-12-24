class_name RestingHands

const PLACE := Vector3(0.24, -0.62, -0.14)
const TOWARD_FINGERS := Vector3(-0.15, -0.35, -1.0)
const BACK_OF_HAND := Vector3(0.6, 0.8, 0.0)
const ELBOW := Vector3(0.5, -0.6, 0.6)
const FINGER_CURL := 0.3


static func pose(side: int) -> HandPose:
	var toward_fingers := ArmSide.mirrored(TOWARD_FINGERS, side)
	var back_of_hand := ArmSide.mirrored(BACK_OF_HAND, side)
	var resting := HandPose.create(
		ArmSide.mirrored(PLACE, side),
		HandPose.palm_facing(toward_fingers, back_of_hand),
		ArmSide.mirrored(ELBOW, side),
		FingerPose.curled(FINGER_CURL)
	)
	resting.weight = 0.0
	return resting
