class_name HunterHingeArm
extends RefCounted

const BACK_OF_ELBOW := Vector3.BACK
const MOST_TWIST := HunterJointLimits.SHOULDER_TWIST - deg_to_rad(3.0)
const FASTEST_SWIVEL := deg_to_rad(7.0)
const FASTEST_EMPTY_BEND := deg_to_rad(6.0)
const SWIVEL_STEP := deg_to_rad(4.0)
const SWIVEL_STEPS := 45

var shoulder_turn := Quaternion.IDENTITY
var elbow_bend := 0.0
var is_empty := false

var _rig: HunterRig
var _arm := 0
var _shown_side := Vector3.ZERO
var _shown_bend := 0.0
var _aimed_side := Vector3.ZERO


func _init(rig: HunterRig, arm: int) -> void:
	_rig = rig
	_arm = arm


func aim(world_wrist: Vector3, world_elbow_direction: Vector3) -> void:
	var upper := _rig.elbows[_arm].position
	var lower := _rig.wrists[_arm].position
	var target := _rig.model.to_local(world_wrist) - _rig.arms[_arm].position
	var wanted_bend := HunterJointLimits.elbow_bend_for(upper, lower, target.length())
	elbow_bend = _without_sudden_bend(wanted_bend)
	var reach := HunterJointLimits.bent_arm(upper, lower, elbow_bend)
	var resting := _frame(reach, BACK_OF_ELBOW)
	var elbow_direction := _rig.model.global_basis.inverse() * world_elbow_direction
	var wanted := _frame(target, elbow_direction) * resting.inverse()
	var direction := target.normalized()
	var arm_basis := _without_excess_twist(wanted, direction)
	arm_basis = _without_sudden_swivel(arm_basis, direction, resting.y)
	_aimed_side = _rig.torso.basis.inverse() * arm_basis * resting.y
	shoulder_turn = arm_basis.get_rotation_quaternion()


func forearm_basis() -> Basis:
	var elbow_turn := Quaternion(Vector3.RIGHT, elbow_bend)
	return _rig.model.global_basis * Basis(shoulder_turn * elbow_turn)


func forget() -> void:
	_shown_side = Vector3.ZERO


func apply(weight: float) -> void:
	_shown_side = _aimed_side
	_shown_bend = elbow_bend
	var arm := _rig.arms[_arm]
	var elbow := _rig.elbows[_arm]
	arm.quaternion = arm.quaternion.normalized().slerp(shoulder_turn, weight)
	elbow.rotation = Vector3(lerpf(elbow.rotation.x, elbow_bend, weight), 0.0, 0.0)


func _without_sudden_bend(wanted_bend: float) -> float:
	if not is_empty or _shown_side.is_zero_approx():
		return wanted_bend
	var change := wanted_bend - _shown_bend
	return _shown_bend + clampf(change, -FASTEST_EMPTY_BEND, FASTEST_EMPTY_BEND)


func _without_sudden_swivel(arm_basis: Basis, direction: Vector3, side: Vector3) -> Basis:
	if _shown_side.is_zero_approx():
		return arm_basis
	var remembered := _rig.torso.basis * _shown_side
	var shown_side := remembered - direction * remembered.dot(direction)
	if shown_side.length_squared() < 0.0001:
		return arm_basis
	var swivel := shown_side.normalized().signed_angle_to(arm_basis * side, direction)
	var excess := swivel - clampf(swivel, -FASTEST_SWIVEL, FASTEST_SWIVEL)
	return Basis(direction, -excess) * arm_basis


func _without_excess_twist(arm_basis: Basis, direction: Vector3) -> Basis:
	var best := arm_basis
	var least_twist := _twist_of(arm_basis)
	if least_twist <= MOST_TWIST:
		return arm_basis
	for step: int in range(1, SWIVEL_STEPS + 1):
		for side: float in [-1.0, 1.0]:
			var swiveled := Basis(direction, side * step * SWIVEL_STEP) * arm_basis
			var twist := _twist_of(swiveled)
			if twist <= MOST_TWIST:
				return swiveled
			if twist < least_twist:
				least_twist = twist
				best = swiveled
	return best


func _twist_of(arm_basis: Basis) -> float:
	var arm_in_chest := _rig.torso.basis.inverse() * arm_basis
	return absf(HunterJointLimits.shoulder_twist(arm_in_chest, _rig.elbows[_arm].position))


static func _frame(along: Vector3, beside: Vector3) -> Basis:
	var main_axis := along.normalized()
	var side_axis := beside - main_axis * beside.dot(main_axis)
	if side_axis.length_squared() < 0.0001:
		side_axis = main_axis.cross(Vector3.RIGHT)
	side_axis = side_axis.normalized()
	return Basis(main_axis, side_axis, main_axis.cross(side_axis))
