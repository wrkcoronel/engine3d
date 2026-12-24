class_name FingerPose
extends RefCounted

enum Finger { THUMB, INDEX, MIDDLE, RING, PINKY }

const FINGER_COUNT := 5
const FULL_FINGER_BEND := Vector3(78.0, 98.0, 58.0)
const FULL_THUMB_BEND := Vector3(12.0, 42.0, 55.0)

var bends := PackedVector3Array()
var spread := 0.0
var thumb_across := 0.0


func _init() -> void:
	bends.resize(FINGER_COUNT)


static func curled(amount: float, fan_degrees := 0.0, thumb_across_degrees := 0.0) -> FingerPose:
	var pose := FingerPose.new()
	pose.bends.fill(FULL_FINGER_BEND * amount)
	pose.bends[Finger.THUMB] = FULL_THUMB_BEND * amount
	pose.spread = fan_degrees
	pose.thumb_across = thumb_across_degrees
	return pose


func with_finger(finger: Finger, joint_bends: Vector3) -> FingerPose:
	bends[finger] = joint_bends
	return self


func with_all_fingers(joint_bends: Vector3) -> FingerPose:
	for finger: int in range(Finger.INDEX, FINGER_COUNT):
		bends[finger] = joint_bends
	return self


func blended_with(other: FingerPose, share: float) -> FingerPose:
	var pose := FingerPose.new()
	for finger: int in FINGER_COUNT:
		pose.bends[finger] = bends[finger].lerp(other.bends[finger], share)
	pose.spread = lerpf(spread, other.spread, share)
	pose.thumb_across = lerpf(thumb_across, other.thumb_across, share)
	return pose
