class_name HunterArmSolver
extends RefCounted

const CHEST_CENTER := Vector3(0, 2.35, .04)
const WRIST_CLEARANCE := Vector3(.46, .65, .52)
const ARM_CLEARANCE := Vector3(.35, .53, .39)
const ELBOW_CANDIDATES := 48
const JOINT_COST := 40.0
const CHEST_COST := 12.0
const TWIST_COST := .6
const CONTINUITY_COST := .25
const FASTEST_SWIVEL := .14

var _rig: HunterRig
var _previous_elbows := {}


func _init(rig: HunterRig) -> void:
	_rig = rig


func forget() -> void:
	_previous_elbows.clear()


func solve(index: int, world_wrist: Vector3, weight: float) -> void:
	var arm := _rig.arms[index]
	var elbow := _rig.elbows[index]
	var upper := elbow.position
	var lower := _rig.wrists[index].position
	var target := _outside_chest(_rig.model.to_local(world_wrist)) - arm.position
	var direction := Vector3.DOWN
	if target.length_squared() > .0001:
		direction = target.normalized()
	var bend := HunterJointLimits.elbow_bend_for(upper, lower, target.length())
	var bent_arm := HunterJointLimits.bent_arm(upper, lower, bend)
	var previous := _previous_lateral(index, direction)
	var wanted := _best_lateral(index, bent_arm, direction, previous)
	var lateral := _swivel_toward(previous, wanted, direction)
	_previous_elbows[index] = _rig.torso.basis.inverse() * lateral
	var arm_basis := _aimed_arm(upper, bent_arm, direction, lateral)
	var arm_rotation := arm_basis.get_rotation_quaternion()
	arm.quaternion = arm.quaternion.normalized().slerp(arm_rotation, weight)
	elbow.rotation = Vector3(lerpf(elbow.rotation.x, bend, weight), 0.0, 0.0)


func _outside_chest(point: Vector3) -> Vector3:
	var chest_point := _rig.torso.transform.affine_inverse() * point
	var relative := (chest_point - CHEST_CENTER) / WRIST_CLEARANCE
	if relative.length() >= 1.0:
		return point
	if relative.length() < .01:
		relative = Vector3(0, 0, -1)
	chest_point = CHEST_CENTER + relative.normalized() * WRIST_CLEARANCE
	return _rig.torso.transform * chest_point


func _previous_lateral(index: int, direction: Vector3) -> Vector3:
	var arm := _rig.arms[index]
	var remembered: Vector3 = arm.basis * _rig.elbows[index].position
	if _previous_elbows.has(index):
		remembered = _rig.torso.basis * (_previous_elbows[index] as Vector3)
	return HunterLimbSolver.pole_beside(direction, remembered, Vector3.BACK)


func _best_lateral(index: int, bent_arm: Vector3, direction: Vector3, previous: Vector3) -> Vector3:
	var upper := _rig.elbows[index].position
	var shoulder := _rig.arms[index].position
	var wrist := shoulder + direction * bent_arm.length()
	var to_chest := _rig.torso.basis.inverse()
	var side := HunterRig.side_sign(index)
	var best := previous
	var best_cost := INF
	for step: int in ELBOW_CANDIDATES:
		var turn := wrapf(step * TAU / ELBOW_CANDIDATES, -PI, PI)
		var lateral := previous.rotated(direction, turn)
		var arm_basis := _aimed_arm(upper, bent_arm, direction, lateral)
		var arm_in_chest := to_chest * arm_basis
		var elbow := shoulder + arm_basis * upper
		var overlap := _chest_overlap(shoulder, elbow) + _chest_overlap(elbow, wrist)
		var twist := HunterJointLimits.shoulder_twist(arm_in_chest, upper)
		var cost := JOINT_COST * HunterJointLimits.shoulder_excess(arm_in_chest, upper, side)
		cost += CHEST_COST * overlap
		cost += TWIST_COST * twist * twist
		cost += CONTINUITY_COST * turn * turn
		if cost < best_cost:
			best_cost = cost
			best = lateral
	return best


func _swivel_toward(previous: Vector3, wanted: Vector3, direction: Vector3) -> Vector3:
	var turn := previous.signed_angle_to(wanted, direction)
	return previous.rotated(direction, clampf(turn, -FASTEST_SWIVEL, FASTEST_SWIVEL))


func _aimed_arm(upper: Vector3, bent_arm: Vector3, direction: Vector3, lateral: Vector3) -> Basis:
	var resting_direction := bent_arm.normalized()
	var resting_lateral := upper - resting_direction * upper.dot(resting_direction)
	var resting := _frame(resting_direction, resting_lateral.normalized())
	return _frame(direction, lateral) * resting.transposed()


func _frame(direction: Vector3, lateral: Vector3) -> Basis:
	return Basis(direction, lateral, direction.cross(lateral))


func _chest_overlap(segment_start: Vector3, segment_end: Vector3) -> float:
	var to_chest := _rig.torso.transform.affine_inverse()
	var start := (to_chest * segment_start - CHEST_CENTER) / ARM_CLEARANCE
	var end := (to_chest * segment_end - CHEST_CENTER) / ARM_CLEARANCE
	var along := end - start
	var closest := clampf(-start.dot(along) / maxf(along.length_squared(), .0001), 0.0, 1.0)
	return maxf(0.0, 1.0 - (start + along * closest).length())
