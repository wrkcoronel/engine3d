class_name CaptivePose
extends RefCounted

const LYING := {
	PlayerCaptivity.Landing.FACE_DOWN: Vector3(1.14, -0.95, 0.22),
	PlayerCaptivity.Landing.FACE_UP: Vector3(1.14, 0.25, 0.12),
	PlayerCaptivity.Landing.LEFT_SIDE: Vector3(1.16, 0.12, 1.2),
	PlayerCaptivity.Landing.RIGHT_SIDE: Vector3(1.16, 0.12, -1.2),
}
const PRONE_DROP := 1.17
const PRONE_PITCH := -0.95

var drop := 0.0
var pitch := 0.0
var roll := 0.0


static func lying(landing: PlayerCaptivity.Landing) -> CaptivePose:
	var drop_pitch_roll: Vector3 = LYING[landing]
	var pose := CaptivePose.new()
	pose.drop = drop_pitch_roll.x
	pose.pitch = drop_pitch_roll.y
	pose.roll = drop_pitch_roll.z
	return pose


static func prone() -> CaptivePose:
	var pose := CaptivePose.new()
	pose.drop = PRONE_DROP
	pose.pitch = PRONE_PITCH
	return pose


func blended_with(other: CaptivePose, share: float) -> CaptivePose:
	var pose := CaptivePose.new()
	pose.drop = lerpf(drop, other.drop, share)
	pose.pitch = lerpf(pitch, other.pitch, share)
	pose.roll = lerpf(roll, other.roll, share)
	return pose
