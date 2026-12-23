class_name HunterArmSolver
extends RefCounted

const CHEST_CENTER := Vector3(0, 2.35, .04)
const WRIST_CLEARANCE := Vector3(.46, .65, .52)
const ARM_CLEARANCE := Vector3(.35, .53, .39)
const ELBOW_CANDIDATES := 96
const CHEST_COST := 1000.0
const SIDE_COST := .15

var _rig: HunterRig
var _previous_elbows := {}


func _init(rig: HunterRig) -> void:
	_rig = rig


func forget() -> void:
	_previous_elbows.clear()


func solve(index: int, world_wrist: Vector3, weight: float) -> void:
	var arm := _rig.arms[index]
	var elbow := _rig.elbows[index]
	var side := HunterRig.side_sign(index)
	var target := _outside_chest(_rig.model.to_local(world_wrist)) - arm.position
	var upper := elbow.position
	var lower := HunterMotionValues.WRIST_FROM_ELBOW * Vector3(side, 1.0, 1.0)
	var longest := upper.length() + lower.length() - .001
	var distance := clampf(target.length(), .05, longest)
	var direction := Vector3.DOWN
	if target.length_squared() > .0001:
		direction = target.normalized()
	var angle := HunterLimbSolver.bend_angle(upper.length(), lower.length(), distance)
	var pole := HunterLimbSolver.pole_beside(direction, Vector3(side, -.15, .3), Vector3.UP)
	var previous: Vector3 = _previous_elbows.get(index, arm.basis * upper)
	var bend := Vector2(cos(angle), sin(angle)) * upper.length()
	var elbow_target := _best_elbow(arm.position, direction, distance, bend, pole, previous)
	_previous_elbows[index] = elbow_target
	var arm_rotation := Quaternion(upper.normalized(), elbow_target.normalized())
	var lower_target := Basis(arm_rotation).inverse() * (direction * distance - elbow_target)
	var elbow_rotation := Quaternion(lower.normalized(), lower_target.normalized())
	arm.quaternion = arm.quaternion.normalized().slerp(arm_rotation, weight)
	elbow.quaternion = elbow.quaternion.normalized().slerp(elbow_rotation, weight)


func _outside_chest(point: Vector3) -> Vector3:
	var chest_point := _rig.torso.transform.affine_inverse() * point
	var relative := (chest_point - CHEST_CENTER) / WRIST_CLEARANCE
	if relative.length() >= 1.0:
		return point
	if relative.length() < .01:
		relative = Vector3(0, 0, -1)
	chest_point = CHEST_CENTER + relative.normalized() * WRIST_CLEARANCE
	return _rig.torso.transform * chest_point


func _best_elbow(
	shoulder: Vector3,
	direction: Vector3,
	distance: float,
	bend: Vector2,
	pole: Vector3,
	previous: Vector3
) -> Vector3:
	var axis := direction.cross(pole).normalized()
	var previous_side := previous - direction * previous.dot(direction)
	previous_side = previous_side.normalized() if previous_side.length() > .01 else pole
	var wrist := shoulder + direction * distance
	var best := Vector3.ZERO
	var best_cost := INF
	for step: int in range(-1, ELBOW_CANDIDATES):
		var turn := step * TAU / float(ELBOW_CANDIDATES)
		var lateral := pole * cos(turn) + axis * sin(turn)
		if step == -1:
			lateral = previous_side
		var candidate := direction * bend.x + lateral * bend.y
		var joint := shoulder + candidate
		var cost := _chest_overlap(shoulder, joint) + _chest_overlap(joint, wrist)
		cost = cost * CHEST_COST + candidate.distance_squared_to(previous)
		cost += SIDE_COST * (1.0 - lateral.dot(pole))
		if cost < best_cost:
			best_cost = cost
			best = candidate
	return best


func _chest_overlap(segment_start: Vector3, segment_end: Vector3) -> float:
	var to_chest := _rig.torso.transform.affine_inverse()
	var start := (to_chest * segment_start - CHEST_CENTER) / ARM_CLEARANCE
	var end := (to_chest * segment_end - CHEST_CENTER) / ARM_CLEARANCE
	var along := end - start
	var closest := clampf(-start.dot(along) / maxf(along.length_squared(), .0001), 0.0, 1.0)
	return maxf(0.0, 1.0 - (start + along * closest).length())
