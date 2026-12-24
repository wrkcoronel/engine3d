class_name HunterGrip
extends RefCounted

const WRIST_BEHIND_NECK := 0.17
const PALM_FROM_NECK := 0.08
const FINGERS_FOLLOW_ARM := 0.5
const WIDEST_WRIST_TURN := 1.2
const SOLVER_PASSES := 4
const FINGERS := Vector3.DOWN
const THUMB := Vector3(-0.766, 0.0, -0.643)
const PALM := Vector3(-0.643, 0.0, 0.766)
const SMALLEST_WEIGHT := 0.001

var _rig: HunterRig
var _fingers: HunterFingers
var _gripping_arm: HunterHingeArm
var _other_arm: HunterHingeArm


func _init(rig: HunterRig) -> void:
	_rig = rig
	_fingers = HunterFingers.new(rig.model)
	_gripping_arm = HunterHingeArm.new(rig, HunterRig.RIGHT)
	_other_arm = HunterHingeArm.new(rig, HunterRig.LEFT)
	_other_arm.is_empty = true


func update(contact: EntityContact) -> void:
	if contact == null:
		_fingers.curl(0.0)
		_gripping_arm.forget()
		_other_arm.forget()
		return
	_fingers.curl(contact.finger_curl)
	if contact.hand_weight >= SMALLEST_WEIGHT:
		_hold_neck(contact)
	if contact.other_hand_weight >= SMALLEST_WEIGHT:
		_other_arm.aim(contact.other_hand_target, contact.other_elbow_direction)
		_other_arm.apply(contact.other_hand_weight)


func _hold_neck(contact: EntityContact) -> void:
	_gripping_arm.is_empty = contact.hand_is_empty
	var neck := contact.hand_target
	var shoulder := _rig.model.to_global(_rig.arms[HunterRig.RIGHT].position)
	var toward_neck := shoulder.direction_to(neck)
	var wanted_hand := gripping_hand(toward_neck) * Basis(THUMB, FINGERS, PALM).inverse()
	var wrist_turn := Quaternion.IDENTITY
	var wrist_place := neck - toward_neck * WRIST_BEHIND_NECK
	for solver_pass: int in SOLVER_PASSES:
		_gripping_arm.aim(wrist_place, contact.elbow_direction)
		var forearm := _gripping_arm.forearm_basis()
		wrist_turn = limited_turn(forearm.inverse() * wanted_hand, contact.hand_turn)
		var hand := forearm * Basis(wrist_turn)
		wrist_place = neck - hand * FINGERS * WRIST_BEHIND_NECK
		wrist_place -= hand * PALM * PALM_FROM_NECK * contact.hand_turn
	_gripping_arm.apply(contact.hand_weight)
	var wrist := _rig.wrists[HunterRig.RIGHT]
	wrist.quaternion = Quaternion.IDENTITY.slerp(wrist_turn, contact.hand_weight)


static func limited_turn(wanted: Basis, share: float) -> Quaternion:
	var turn := wanted.get_rotation_quaternion()
	var angle := Quaternion.IDENTITY.angle_to(turn)
	if angle < 0.001:
		return Quaternion.IDENTITY
	var allowed := minf(angle, WIDEST_WRIST_TURN) * share
	return Quaternion.IDENTITY.slerp(turn, allowed / angle)


static func gripping_hand(toward_neck: Vector3) -> Basis:
	var level := Vector3(toward_neck.x, 0.0, toward_neck.z).normalized()
	if level.is_zero_approx():
		level = Vector3.FORWARD
	var fingers := level.lerp(toward_neck, FINGERS_FOLLOW_ARM).normalized()
	var thumb := (Vector3.UP - fingers * fingers.y).normalized()
	var handedness := signf(FINGERS.cross(PALM).dot(THUMB))
	var palm := thumb.cross(fingers) * handedness
	return Basis(thumb, fingers, palm)
