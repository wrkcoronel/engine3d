class_name ArmBones
extends RefCounted

const SUFFIXES: Array[String] = ["_E", "_D"]
const FINGER_NAMES: Array[String] = ["Polegar", "Indicador", "Medio", "Anelar", "Minimo"]
const JOINT_COUNT := 3
const REST_FINGER_BEND := Vector3(9.0, 17.0, 9.0)
const REST_THUMB_BEND := Vector3(0.0, 10.0, 8.0)
const FAN: Array[float] = [0.0, 1.0, 0.2, -0.55, -1.2]
const MIDDLE_TWIST := deg_to_rad(45.0)
const TWIST_AT_ELBOW := 0.35
const FURTHEST_TWIST := deg_to_rad(200.0)
const SLEEVE_TURN_SPEED := deg_to_rad(360.0)
const LARGEST_SLEEVE_STEP := deg_to_rad(5.0)

var _skeleton: Skeleton3D
var _side_sign := 1.0
var _upper := 0
var _lower := 0
var _twist := 0
var _hand := 0
var _twist_angle := MIDDLE_TWIST
var _sleeve_turn := 0.0
var _is_sleeve_loose := true
var _fingers: Array[PackedInt32Array] = []


func _init(skeleton: Skeleton3D, side: int) -> void:
	_skeleton = skeleton
	_side_sign = ArmSide.sign_of(side)
	var suffix := SUFFIXES[side]
	_upper = skeleton.find_bone("Braco" + suffix)
	_lower = skeleton.find_bone("Antebraco" + suffix)
	_twist = skeleton.find_bone("Torcao" + suffix)
	_hand = skeleton.find_bone("Mao" + suffix)
	for finger_name: String in FINGER_NAMES:
		var joints := PackedInt32Array()
		for joint: int in JOINT_COUNT:
			joints.append(skeleton.find_bone(finger_name + str(joint + 1) + suffix))
		_fingers.append(joints)


func apply(reach: ArmReach, palm_basis: Basis, fingers: FingerPose) -> void:
	var outward := reach.bend_normal * _side_sign
	var upper_direction := reach.shoulder.direction_to(reach.elbow)
	var lower_direction := reach.elbow.direction_to(reach.wrist)
	var back_of_hand := _back_without_wrist_bend(palm_basis, lower_direction)
	var turn_axis := -lower_direction * _side_sign
	var twist := outward.signed_angle_to(back_of_hand, turn_axis)
	_twist_angle = _continued(twist)
	_turn_sleeve(_twist_angle * TWIST_AT_ELBOW)
	var back_at_elbow := outward.rotated(turn_axis, _sleeve_turn)
	var halfway := reach.elbow.lerp(reach.wrist, 0.5)
	var upper_pose := Transform3D(_along(upper_direction, outward), reach.shoulder)
	var lower_pose := Transform3D(_along(lower_direction, back_at_elbow), reach.elbow)
	var twist_pose := Transform3D(_along(lower_direction, back_of_hand), halfway)
	var hand_pose := Transform3D(_along(-palm_basis.z, palm_basis.y), reach.wrist)
	_skeleton.set_bone_pose(_upper, upper_pose)
	_skeleton.set_bone_pose(_lower, upper_pose.affine_inverse() * lower_pose)
	_skeleton.set_bone_pose(_twist, lower_pose.affine_inverse() * twist_pose)
	_skeleton.set_bone_pose(_hand, twist_pose.affine_inverse() * hand_pose)
	_bend_fingers(fingers)


func forget_twist() -> void:
	_twist_angle = MIDDLE_TWIST
	_is_sleeve_loose = true


func _continued(twist: float) -> float:
	var continued := _twist_angle + wrapf(twist - _twist_angle, -PI, PI)
	if absf(continued - MIDDLE_TWIST) <= FURTHEST_TWIST:
		return continued
	return MIDDLE_TWIST + wrapf(twist - MIDDLE_TWIST, -PI, PI)


func _turn_sleeve(wanted_turn: float) -> void:
	if _is_sleeve_loose:
		_sleeve_turn = wanted_turn
		_is_sleeve_loose = false
		return
	var largest_step := SLEEVE_TURN_SPEED * _skeleton.get_process_delta_time()
	largest_step = minf(largest_step, LARGEST_SLEEVE_STEP)
	_sleeve_turn = move_toward(_sleeve_turn, wanted_turn, largest_step)


func _bend_fingers(pose: FingerPose) -> void:
	for finger: int in _fingers.size():
		var rest_bend := REST_FINGER_BEND
		if finger == FingerPose.Finger.THUMB:
			rest_bend = REST_THUMB_BEND
		var bend := pose.bends[finger] - rest_bend
		for joint: int in JOINT_COUNT:
			_bend_joint(_fingers[finger][joint], bend[joint])
		_fan_out(finger, pose)


func _bend_joint(bone: int, degrees: float) -> void:
	var rest := _skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
	var closing := Quaternion(Vector3.RIGHT, -deg_to_rad(degrees))
	_skeleton.set_bone_pose_rotation(bone, rest * closing)


func _fan_out(finger: int, pose: FingerPose) -> void:
	var bone := _fingers[finger][0]
	var turn := Quaternion(Vector3.BACK, deg_to_rad(pose.spread * FAN[finger]) * _side_sign)
	if finger == FingerPose.Finger.THUMB:
		turn = Quaternion(Vector3.UP, -deg_to_rad(pose.thumb_across) * _side_sign)
	_skeleton.set_bone_pose_rotation(bone, turn * _skeleton.get_bone_pose_rotation(bone))


func _back_without_wrist_bend(palm_basis: Basis, lower_direction: Vector3) -> Vector3:
	var toward_fingers := -palm_basis.z
	if toward_fingers.dot(lower_direction) < -0.999:
		return palm_basis.y
	return Quaternion(toward_fingers, lower_direction) * palm_basis.y


static func _along(direction: Vector3, back: Vector3) -> Basis:
	return Basis(direction.cross(back).normalized(), direction, back)
