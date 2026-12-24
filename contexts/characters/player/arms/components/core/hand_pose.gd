class_name HandPose
extends RefCounted

var palm := Transform3D.IDENTITY
var elbow_direction := Vector3.DOWN
var fingers := FingerPose.new()
var weight := 1.0
var shoulder_shift := Vector3.ZERO


static func create(
	place: Vector3, orientation: Basis, elbow: Vector3, finger_pose: FingerPose
) -> HandPose:
	var pose := HandPose.new()
	pose.palm = Transform3D(orientation, place)
	pose.elbow_direction = elbow
	pose.fingers = finger_pose
	return pose


static func palm_facing(toward_fingers: Vector3, back_of_hand: Vector3) -> Basis:
	var backward := -toward_fingers.normalized()
	var sideways := back_of_hand.cross(backward).normalized()
	var straight_back := backward.cross(sideways)
	return Basis(sideways, straight_back, backward)


func moved_by(frame: Transform3D) -> HandPose:
	var pose := HandPose.create(
		Vector3.ZERO, Basis.IDENTITY, frame.basis * elbow_direction, fingers
	)
	pose.palm = frame * palm
	pose.weight = weight
	pose.shoulder_shift = shoulder_shift
	return pose


func blended_with(other: HandPose, share: float) -> HandPose:
	var pose := HandPose.new()
	var turn := palm.basis.get_rotation_quaternion()
	var other_turn := other.palm.basis.get_rotation_quaternion()
	pose.palm.basis = Basis(turn.slerp(other_turn, share))
	pose.palm.origin = palm.origin.lerp(other.palm.origin, share)
	pose.elbow_direction = elbow_direction.lerp(other.elbow_direction, share)
	pose.fingers = fingers.blended_with(other.fingers, share)
	pose.weight = lerpf(weight, other.weight, share)
	pose.shoulder_shift = shoulder_shift.lerp(other.shoulder_shift, share)
	return pose
