class_name FallingHands

const FLAIL_WIDTH := Vector3(0.05, 0.075, 0.05)
const FINGERS_OPEN := 0.12
const FINGERS_FAN := 11.0
const ELBOW := Vector3(0.9, -0.45, 0.1)
const LET_GO_OF_HUNTER := 0.3
const LOOK_FOR_GROUND := 0.75


static func pose(side: int, landing: PlayerCaptivity.Landing, clock: float) -> HandPose:
	match landing:
		PlayerCaptivity.Landing.FACE_DOWN:
			return _brace_ahead(side, clock)
		PlayerCaptivity.Landing.FACE_UP:
			var opened := smoothstep(LET_GO_OF_HUNTER, LOOK_FOR_GROUND, clock)
			return _lost_support(side, clock).blended_with(_arms_thrown_back(side, clock), opened)
	if side == lower_side_of(landing):
		return _reach_for_the_side(side, clock)
	return _shield_face(side, clock)


static func lower_side_of(landing: PlayerCaptivity.Landing) -> int:
	if landing == PlayerCaptivity.Landing.RIGHT_SIDE:
		return ArmSide.RIGHT
	return ArmSide.LEFT


static func _brace_ahead(side: int, clock: float) -> HandPose:
	var fingers_and_back: Array[Vector3] = [Vector3(-0.15, 0.85, -0.55), Vector3(0.2, 0.55, 0.8)]
	return _flailing(side, clock, Vector3(0.2, -0.08, -0.46), fingers_and_back, 0.7)


static func _lost_support(side: int, clock: float) -> HandPose:
	var fingers_and_back: Array[Vector3] = [Vector3(-0.1, 0.35, -0.95), Vector3(0.45, 0.8, 0.3)]
	return _flailing(side, clock, Vector3(0.17, -0.06, -0.56), fingers_and_back, 0.6)


static func _arms_thrown_back(side: int, clock: float) -> HandPose:
	var fingers_and_back: Array[Vector3] = [Vector3(0.6, 0.6, -0.5), Vector3(-0.15, 0.6, 0.75)]
	return _flailing(side, clock, Vector3(0.37, -0.03, -0.36), fingers_and_back, 1.0)


static func _reach_for_the_side(side: int, clock: float) -> HandPose:
	var fingers_and_back: Array[Vector3] = [Vector3(0.45, 0.45, -0.75), Vector3(-0.35, 0.8, 0.35)]
	return _flailing(side, clock, Vector3(0.35, -0.1, -0.38), fingers_and_back, 0.8)


static func _shield_face(side: int, clock: float) -> HandPose:
	var fingers_and_back: Array[Vector3] = [Vector3(-0.75, 0.6, -0.25), Vector3(0.1, 0.3, 0.95)]
	return _flailing(side, clock, Vector3(0.04, 0.0, -0.36), fingers_and_back, 0.45)


static func _flailing(
	side: int, clock: float, place: Vector3, fingers_and_back: Array[Vector3], amount: float
) -> HandPose:
	var wave := sin(clock * 11.0 + side * 1.9)
	var toward_fingers := ArmSide.mirrored(fingers_and_back[0], side)
	toward_fingers += Vector3(wave * 0.22 * amount, 0.0, 0.0)
	var back := ArmSide.mirrored(fingers_and_back[1], side)
	var orientation := HandPose.palm_facing(toward_fingers, back)
	var moving_place := ArmSide.mirrored(place, side) + _flail(side, clock) * amount
	var fingers := FingerPose.curled(FINGERS_OPEN + wave * 0.07, FINGERS_FAN)
	return HandPose.create(moving_place, orientation, ArmSide.mirrored(ELBOW, side), fingers)


static func _flail(side: int, clock: float) -> Vector3:
	var phase := side * 2.4
	var across := sin(clock * 8.5 + phase)
	var upward := sin(clock * 10.5 + phase * 1.3)
	var forward := cos(clock * 7.5 + phase)
	return Vector3(across, upward, forward) * FLAIL_WIDTH
