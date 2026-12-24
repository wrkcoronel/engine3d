class_name LyingHands

const PALM_PRESS := -0.003
const LIMP_HEIGHT := 0.004
const PALM_UP_HEIGHT := 0.034
const PRONE_SIDEWAYS := 0.21
const PRONE_FORWARD := 0.155
const DAZED_START := 0.25
const DAZED_END := 0.7
const DAZED_PLACE := Vector3(0.05, -0.1, -0.36)
const LIMP := 0.3


static func pose(
	side: int, landing: PlayerCaptivity.Landing, progress: float, context: HandPoseContext
) -> HandPose:
	var frame := CaptiveFrame.from_context(context)
	match landing:
		PlayerCaptivity.Landing.FACE_DOWN:
			return braced(side, frame)
		PlayerCaptivity.Landing.FACE_UP:
			return _on_the_back(side, progress, frame, context)
	if side == FallingHands.lower_side_of(landing):
		return _lower_arm(side, frame)
	return _upper_arm(side, frame)


static func braced(side: int, frame: CaptiveFrame) -> HandPose:
	var spot := frame.spot_at(ArmSide.sign_of(side) * PRONE_SIDEWAYS, PRONE_FORWARD)
	var heading := frame.direction(ArmSide.mirrored(Vector3(-0.28, 0.0, -1.0), side))
	var elbow := frame.direction(ArmSide.mirrored(Vector3(1.0, 0.45, 0.2), side))
	var fingers := FingerPose.curled(0.1, 7.0)
	return spot.palm_down(heading, PALM_PRESS, elbow, fingers)


static func _on_the_back(
	side: int, progress: float, frame: CaptiveFrame, context: HandPoseContext
) -> HandPose:
	var spot := frame.spot_at(ArmSide.sign_of(side) * 0.46, 0.2)
	var heading := frame.direction(ArmSide.mirrored(Vector3(0.75, 0.0, -0.65), side))
	var elbow := frame.direction(ArmSide.mirrored(Vector3(0.5, 0.2, 0.6), side))
	var fallen := spot.palm_up(heading, PALM_UP_HEIGHT, elbow, FingerPose.curled(0.35, 3.0))
	if side == ArmSide.LEFT:
		return fallen
	var raised := smoothstep(DAZED_START, DAZED_END, progress)
	return fallen.blended_with(_dazed(progress).moved_by(context.view), raised)


static func _dazed(progress: float) -> HandPose:
	var sway := Vector3(sin(progress * 9.0) * 0.02, sin(progress * 6.0) * 0.015, 0.0)
	var orientation := HandPose.palm_facing(Vector3(-0.5, 0.75, -0.25), Vector3(0.25, 0.3, -0.9))
	var fingers := FingerPose.curled(0.33, 5.0)
	return HandPose.create(DAZED_PLACE + sway, orientation, Vector3(0.9, -0.6, 0.1), fingers)


static func _lower_arm(side: int, frame: CaptiveFrame) -> HandPose:
	var side_sign := ArmSide.sign_of(side)
	var spot := frame.spot_at(side_sign * 0.03, 0.44)
	var heading := frame.direction(Vector3(side_sign * 0.35, 0.0, -1.0))
	var elbow := frame.direction(Vector3(side_sign * -0.5, 0.7, 0.3))
	return spot.palm_up(heading, PALM_UP_HEIGHT, elbow, FingerPose.curled(0.34, 3.0))


static func _upper_arm(side: int, frame: CaptiveFrame) -> HandPose:
	var side_sign := ArmSide.sign_of(side)
	var spot := frame.spot_at(side_sign * 0.05, 0.35)
	var heading := frame.direction(Vector3(side_sign * -0.75, 0.0, -0.7))
	var elbow := frame.direction(Vector3(side_sign * 0.7, 0.8, 0.0))
	return spot.palm_down(heading, LIMP_HEIGHT, elbow, FingerPose.curled(LIMP * 0.7, 4.0))
