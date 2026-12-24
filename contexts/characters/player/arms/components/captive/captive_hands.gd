class_name CaptiveHands
extends HandPoseSource

const BLEND_SECONDS := {
	PlayerCaptivity.State.FREE: 0.35,
	PlayerCaptivity.State.HELD: 0.2,
	PlayerCaptivity.State.FLYING: 0.22,
	PlayerCaptivity.State.DOWN: 0.26,
	PlayerCaptivity.State.RISING: 0.25,
}
const SMALLEST_WEIGHT := 0.01

var _state := PlayerCaptivity.State.FREE
var _landing := PlayerCaptivity.Landing.FACE_UP
var _clock := 1.0
var _departures: Array[HandPose] = [HandPose.new(), HandPose.new()]
var _last_view := Transform3D.IDENTITY
var _grip := GripHands.new()
var _rise := RisingHands.new()


func update(context: HandPoseContext) -> void:
	var captivity := context.rig.captivity
	if _has_changed(captivity):
		_depart(captivity)
	_clock += context.delta
	var arrived := smoothstep(0.0, _blend_seconds(), _clock)
	for side: int in ArmSide.BOTH:
		hands[side] = _pose(side, arrived, context)
	_last_view = context.view


func _has_changed(captivity: PlayerCaptivity) -> bool:
	if captivity.state != _state:
		return true
	if captivity.is_held():
		return false
	return captivity.landing != _landing


func _blend_seconds() -> float:
	return BLEND_SECONDS[_state]


func _depart(captivity: PlayerCaptivity) -> void:
	if _state != captivity.state:
		_grip.let_go()
		_rise.begin()
	_state = captivity.state
	_landing = captivity.landing
	_clock = 0.0
	for side: int in ArmSide.BOTH:
		_departures[side] = hands[side].moved_by(_last_view.affine_inverse())


func _pose(side: int, arrived: float, context: HandPoseContext) -> HandPose:
	var departure := _departures[side].moved_by(context.view)
	if _state == PlayerCaptivity.State.FREE:
		departure.weight *= 1.0 - arrived
		return departure
	var wanted := _wanted(side, context)
	if departure.weight < SMALLEST_WEIGHT:
		wanted.weight = arrived
		return wanted
	var pose := departure.blended_with(wanted, arrived)
	if _state == PlayerCaptivity.State.HELD:
		return pose
	if arrived >= 1.0 and _is_planted(side, context.rig.captivity):
		return pose
	return _above_ground(pose, context)


func _is_planted(side: int, captivity: PlayerCaptivity) -> bool:
	return _state == PlayerCaptivity.State.RISING and _rise.is_planted(side, captivity)


func _wanted(side: int, context: HandPoseContext) -> HandPose:
	match _state:
		PlayerCaptivity.State.HELD:
			return _grip.pose(side, context, _clock)
		PlayerCaptivity.State.FLYING:
			return FallingHands.pose(side, _landing, _clock).moved_by(context.view)
		PlayerCaptivity.State.DOWN:
			return LyingHands.pose(side, _landing, context.rig.captivity.progress, context)
	return _rise.pose(side, context)


func _above_ground(pose: HandPose, context: HandPoseContext) -> HandPose:
	var deepest := context.view.origin.y - GroundSpot.RAY_BELOW
	var spot := GroundSpot.below(pose.palm.origin, deepest, context.world)
	return spot.lifted(pose)
