class_name ArmSide

const LEFT := 0
const RIGHT := 1
const BOTH: Array[int] = [LEFT, RIGHT]


static func sign_of(side: int) -> float:
	if side == LEFT:
		return -1.0
	return 1.0


static func other(side: int) -> int:
	return RIGHT - side


static func mirrored(right_side_vector: Vector3, side: int) -> Vector3:
	return right_side_vector * Vector3(sign_of(side), 1.0, 1.0)
