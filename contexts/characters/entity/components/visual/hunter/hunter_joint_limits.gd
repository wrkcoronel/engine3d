class_name HunterJointLimits
extends RefCounted

const STRAIGHTEST_ELBOW := deg_to_rad(5.0)
const TIGHTEST_ELBOW := deg_to_rad(135.0)
const STRAIGHTEST_KNEE := deg_to_rad(5.0)
const SHOULDER_TWIST := deg_to_rad(75.0)
const ARM_BEHIND := .7
const ARM_INWARD := .35
const WRIST_BEND := deg_to_rad(80.0)
const FOOT_TURN := deg_to_rad(40.0)
const NECK_TURN := deg_to_rad(60.0)


static func elbow_bend_for(upper: Vector3, lower: Vector3, distance: float) -> float:
	var straight := upper.y * lower.y + upper.z * lower.z
	var crossed := upper.z * lower.y - upper.y * lower.z
	var strength := Vector2(straight, crossed).length()
	var squares := distance * distance - upper.length_squared() - lower.length_squared()
	var wanted := squares * .5 - upper.x * lower.x
	var bend := atan2(crossed, straight) + acos(clampf(wanted / strength, -1.0, 1.0))
	return clampf(bend, STRAIGHTEST_ELBOW, TIGHTEST_ELBOW)


static func bent_arm(upper: Vector3, lower: Vector3, bend: float) -> Vector3:
	return upper + Basis(Vector3.RIGHT, bend) * lower


static func arm_reach(upper: Vector3, lower: Vector3, bend: float) -> float:
	return bent_arm(upper, lower, bend).length()


static func leg_reach(upper_length: float, lower_length: float) -> float:
	var squares := upper_length * upper_length + lower_length * lower_length
	return sqrt(squares + 2.0 * upper_length * lower_length * cos(STRAIGHTEST_KNEE))


static func limited_turn(turn: Quaternion, limit: float) -> Quaternion:
	var angle := Quaternion.IDENTITY.angle_to(turn)
	if angle <= limit:
		return turn
	return Quaternion.IDENTITY.slerp(turn, limit / angle)


static func shoulder_twist(arm_in_chest: Basis, upper: Vector3) -> float:
	var along := upper.normalized()
	var raised_forward := Basis(Vector3.RIGHT, PI * .5)
	var forward := raised_forward * along
	var direction := arm_in_chest * along
	var untwisted := Basis(Quaternion(forward, direction)) * raised_forward
	var turn := (untwisted.inverse() * arm_in_chest).get_rotation_quaternion()
	var around := Vector3(turn.x, turn.y, turn.z).dot(along)
	return wrapf(2.0 * atan2(around, turn.w), -PI, PI)


static func shoulder_excess(arm_in_chest: Basis, upper: Vector3, side: float) -> float:
	var direction := arm_in_chest * upper.normalized()
	var twist := absf(shoulder_twist(arm_in_chest, upper))
	var excess := maxf(twist - SHOULDER_TWIST, 0.0)
	excess += maxf(direction.z - ARM_BEHIND, 0.0)
	excess += maxf(-direction.x * side - ARM_INWARD, 0.0)
	return excess
