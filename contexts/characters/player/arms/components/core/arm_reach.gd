class_name ArmReach
extends RefCounted

const UPPER_LENGTH := 0.29
const LOWER_LENGTH := 0.262
const LONGEST := (UPPER_LENGTH + LOWER_LENGTH) * 0.992
const SHORTEST := 0.12
const SHOULDER_GIVE := 0.12
const SHOULDER_PLACE := Vector3(0.19, -0.24, 0.06)
const PALM_FROM_WRIST := Vector3(0.0, -0.0185, -0.055)

var shoulder := Vector3.ZERO
var elbow := Vector3.ZERO
var wrist := Vector3.ZERO
var bend_normal := Vector3.RIGHT


static func shoulder_in_view(side: int) -> Vector3:
	return ArmSide.mirrored(SHOULDER_PLACE, side)


static func wrist_of(palm: Transform3D) -> Vector3:
	return palm.origin - palm.basis * PALM_FROM_WRIST


static func strain(from_shoulder: Vector3, palm: Transform3D) -> float:
	return from_shoulder.distance_to(wrist_of(palm)) / (LONGEST + SHOULDER_GIVE)


static func toward(
	from_shoulder: Vector3, wanted_wrist: Vector3, elbow_direction: Vector3
) -> ArmReach:
	var reach := ArmReach.new()
	var path := wanted_wrist - from_shoulder
	var direction := Vector3.FORWARD
	if not path.is_zero_approx():
		direction = path.normalized()
	var missing := clampf(path.length() - LONGEST, 0.0, SHOULDER_GIVE)
	reach.shoulder = from_shoulder + direction * missing
	var distance := clampf(path.length() - missing, SHORTEST, LONGEST)
	reach.wrist = reach.shoulder + direction * distance
	var pole := _beside(direction, elbow_direction)
	var angle := _bend_angle(distance)
	var elbow_offset := direction * cos(angle) + pole * sin(angle)
	reach.elbow = reach.shoulder + elbow_offset * UPPER_LENGTH
	reach.bend_normal = pole.cross(direction)
	return reach


static func _beside(direction: Vector3, wanted: Vector3) -> Vector3:
	var pole := wanted - direction * wanted.dot(direction)
	if pole.length_squared() < 0.0001:
		pole = direction.cross(Vector3.RIGHT)
	if pole.length_squared() < 0.0001:
		pole = direction.cross(Vector3.UP)
	return pole.normalized()


static func _bend_angle(distance: float) -> float:
	var upper_squared := UPPER_LENGTH * UPPER_LENGTH
	var lower_squared := LOWER_LENGTH * LOWER_LENGTH
	var numerator := upper_squared + distance * distance - lower_squared
	var cosine := numerator / (2.0 * UPPER_LENGTH * distance)
	return acos(clampf(cosine, -1.0, 1.0))
