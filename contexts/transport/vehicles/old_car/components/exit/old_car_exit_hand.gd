class_name OldCarExitHand

const REACH_START := 0.1
const REACH_END := 0.5
const RELEASE_START := 1.05
const RELEASE_END := 1.4
const PULL_FINGER_BEND := Vector3(40.0, 66.0, 36.0)
const PULL_THUMB_BEND := Vector3(6.0, 26.0, 28.0)
const PULL_ELBOW := Vector3(-0.3, -1.0, 0.3)
const LOWERED_PLACE := Vector3(-0.5, 0.45, 0.2)


static func left_pose_at(moment: float, from_wheel: HandPose, door_pull: Transform3D) -> HandPose:
	var on_door := _on_door_pull(door_pull)
	var reaching := smoothstep(REACH_START, REACH_END, moment)
	var pose := from_wheel.blended_with(on_door, reaching)
	var releasing := smoothstep(RELEASE_START, RELEASE_END, moment)
	return pose.blended_with(_lowered(on_door), releasing)


static func is_done_at(moment: float) -> bool:
	return moment > RELEASE_END


static func _on_door_pull(door_pull: Transform3D) -> HandPose:
	var toward_fingers := door_pull.basis * Vector3(-0.75, -0.1, -0.65)
	var back_of_hand := door_pull.basis * Vector3(0.45, 0.85, 0.1)
	var orientation := HandPose.palm_facing(toward_fingers, back_of_hand)
	var fingers := FingerPose.new()
	fingers.with_all_fingers(PULL_FINGER_BEND)
	fingers.with_finger(FingerPose.Finger.THUMB, PULL_THUMB_BEND)
	return HandPose.create(door_pull.origin, orientation, PULL_ELBOW, fingers)


static func _lowered(pose: HandPose) -> HandPose:
	return HandPose.create(LOWERED_PLACE, pose.palm.basis, PULL_ELBOW, pose.fingers)
