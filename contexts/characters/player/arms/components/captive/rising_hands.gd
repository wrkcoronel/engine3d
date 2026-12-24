class_name RisingHands
extends RefCounted

const PUSH_SIDEWAYS := 0.16
const PUSH_FORWARD := 0.215
const HOVER_HEIGHT := 0.07
const PLANT_SHARE := 0.08
const HELPER_PLANT_AT := 0.12
const LATEST_RELEASE := 0.72
const LARGEST_STRAIN := 0.985
const LEAVE_SECONDS := 0.4
const CROSS_END := 0.55
const HOVER_START := 0.4
const CROSS_PLACE := Vector3(-0.07, -0.13, -0.4)
const CROSS_FINGERS := Vector3(-0.8, 0.25, -0.55)
const CROSS_BACK := Vector3(0.15, 0.8, 0.55)
const PRESSED_FINGERS := Vector3(8.0, 3.0, 2.0)
const PRESSED_THUMB := Vector3(0.0, 8.0, 4.0)
const PRESSED_FAN := 8.0

var _targets: Array[HandPose] = [null, null]
var _seconds_since_release: Array[float] = [-1.0, -1.0]


func begin() -> void:
	_targets = [null, null]
	_seconds_since_release = [-1.0, -1.0]


static func pushes(side: int, landing: PlayerCaptivity.Landing) -> bool:
	if landing == PlayerCaptivity.Landing.FACE_DOWN:
		return true
	return side != FallingHands.lower_side_of(landing)


static func push_share(progress: float, roll_share: float) -> float:
	return clampf(inverse_lerp(roll_share, 1.0, progress), 0.0, 1.0)


func is_planted(side: int, captivity: PlayerCaptivity) -> bool:
	if _seconds_since_release[side] >= 0.0:
		return false
	return _planted_share(side, captivity) >= 1.0


func pose(side: int, context: HandPoseContext) -> HandPose:
	if _targets[side] == null:
		_targets[side] = _find_target(side, context)
	var captivity := context.rig.captivity
	if _seconds_since_release[side] < 0.0 and _must_release(side, context):
		_seconds_since_release[side] = 0.0
	if _seconds_since_release[side] >= 0.0:
		return _leaving(side, context)
	var planted := _planted_share(side, captivity)
	if planted >= 1.0:
		return _targets[side]
	return _approach(side, context).blended_with(_targets[side], planted)


func _planted_share(side: int, captivity: PlayerCaptivity) -> float:
	if captivity.landing == PlayerCaptivity.Landing.FACE_DOWN:
		return 1.0
	var start := HELPER_PLANT_AT
	if pushes(side, captivity.landing):
		start = 0.0
	var push := push_share(captivity.progress, captivity.roll_share)
	return smoothstep(start, start + PLANT_SHARE, push)


func _must_release(side: int, context: HandPoseContext) -> bool:
	var captivity := context.rig.captivity
	if not is_planted(side, captivity):
		return false
	if push_share(captivity.progress, captivity.roll_share) > LATEST_RELEASE:
		return true
	return ArmReach.strain(context.shoulder(side), _targets[side].palm) > LARGEST_STRAIN


func _leaving(side: int, context: HandPoseContext) -> HandPose:
	_seconds_since_release[side] += context.delta
	var gone := smoothstep(0.0, LEAVE_SECONDS, _seconds_since_release[side])
	var resting := RestingHands.pose(side).moved_by(context.view)
	resting.weight = 1.0
	return _targets[side].blended_with(resting, gone)


func _find_target(side: int, context: HandPoseContext) -> HandPose:
	var frame := CaptiveFrame.from_context(context)
	if context.rig.captivity.landing == PlayerCaptivity.Landing.FACE_DOWN:
		return LyingHands.braced(side, frame)
	var spot := frame.spot_at(ArmSide.sign_of(side) * PUSH_SIDEWAYS, PUSH_FORWARD)
	var heading := frame.direction(ArmSide.mirrored(Vector3(-0.2, 0.0, -1.0), side))
	var elbow := frame.direction(ArmSide.mirrored(Vector3(0.9, 0.4, 0.5), side))
	var fingers := FingerPose.new().with_all_fingers(PRESSED_FINGERS)
	fingers.with_finger(FingerPose.Finger.THUMB, PRESSED_THUMB)
	fingers.spread = PRESSED_FAN
	return spot.palm_down(heading, LyingHands.PALM_PRESS, elbow, fingers)


func _approach(side: int, context: HandPoseContext) -> HandPose:
	var captivity := context.rig.captivity
	var turn := clampf(captivity.progress / captivity.roll_share, 0.0, 1.0)
	var pose_now := LyingHands.pose(side, captivity.landing, 1.0, context)
	if pushes(side, captivity.landing):
		var crossed := smoothstep(0.0, CROSS_END, turn)
		pose_now = pose_now.blended_with(_crossing(side).moved_by(context.view), crossed)
	var hovering := _targets[side].moved_by(Transform3D(Basis.IDENTITY, Vector3.UP * HOVER_HEIGHT))
	return pose_now.blended_with(hovering, smoothstep(HOVER_START, 1.0, turn))


func _crossing(side: int) -> HandPose:
	var toward_fingers := ArmSide.mirrored(CROSS_FINGERS, side)
	var back := ArmSide.mirrored(CROSS_BACK, side)
	var orientation := HandPose.palm_facing(toward_fingers, back)
	var place := ArmSide.mirrored(CROSS_PLACE, side)
	var elbow := ArmSide.mirrored(Vector3(0.9, -0.3, 0.2), side)
	return HandPose.create(place, orientation, elbow, FingerPose.curled(0.25, 6.0))
