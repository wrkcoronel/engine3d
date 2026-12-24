class_name HunterLimbSolver
extends RefCounted


static func solve_leg(rig: HunterRig, index: int, foot: HunterFoot) -> void:
	var leg := rig.legs[index]
	var knee := rig.knees[index]
	var ankle := rig.ankles[index]
	var target := rig.model.to_local(foot.target) - leg.position
	var upper_length := knee.position.length()
	var lower_length := ankle.position.length()
	var longest := HunterJointLimits.leg_reach(upper_length, lower_length)
	var distance := clampf(target.length(), .05, longest)
	var direction := target.normalized()
	if direction.length_squared() < .01:
		direction = Vector3.DOWN
	var pole := pole_beside(direction, Vector3.FORWARD, Vector3.RIGHT)
	var angle := bend_angle(upper_length, lower_length, distance)
	var knee_target := direction * cos(angle) * upper_length + pole * sin(angle) * upper_length
	leg.quaternion = Quaternion(knee.position.normalized(), knee_target.normalized())
	var lower_target := leg.basis.inverse() * (direction * distance - knee_target)
	knee.quaternion = Quaternion(ankle.position.normalized(), lower_target.normalized())
	var parent_basis := rig.model.global_basis * leg.basis * knee.basis
	var sole := Basis(Vector3.UP, foot.heading)
	ankle.basis = parent_basis.inverse() * sole * Basis(Vector3.RIGHT, foot.pitch)


static func pole_beside(direction: Vector3, wanted: Vector3, fallback: Vector3) -> Vector3:
	var pole := wanted - direction * wanted.dot(direction)
	if pole.length_squared() < .01:
		pole = fallback
	return pole.normalized()


static func bend_angle(upper_length: float, lower_length: float, distance: float) -> float:
	var upper_squared := upper_length * upper_length
	var lower_squared := lower_length * lower_length
	var numerator := upper_squared + distance * distance - lower_squared
	var cosine := numerator / (2.0 * upper_length * distance)
	return acos(clampf(cosine, -1.0, 1.0))
