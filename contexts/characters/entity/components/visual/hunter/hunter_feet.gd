class_name HunterFeet
extends RefCounted

signal stepped

const SLOW := HunterMotionValues.SLOW
const BODY := HunterMotionValues.BODY
const STANDING_BELOW := .025
const STEP_SOUND_PAUSE := .08
const LANDING_CORRECTION_RATE := 12.0
const HEEL_LIFTS_AT := .45
const HEEL_LIFTED_AT := .95
const TIPTOE_AT := 1.2
const NARROWEST_STANCE := .2
const WIDEST_STEP := .5
const LARGEST_STEP_TURN := .5
const CROSSED_BELOW := .08
const TIPTOE_PITCH := .45

var feet: Array[HunterFoot] = []

var _rig: HunterRig
var _gait: HunterGait
var _ground: HunterGround
var _phases: HunterFootPhases
var _replanter: HunterFootReplant
var _slope: HunterFootSlope
var _step_sound_timer := 0.0


func _init(rig: HunterRig, gait: HunterGait, ground: HunterGround) -> void:
	_rig = rig
	_gait = gait
	_ground = ground
	_phases = HunterFootPhases.new(gait, feet)
	_replanter = HunterFootReplant.new(gait, feet, _phases)
	_slope = HunterFootSlope.new(gait, ground)


func reset() -> void:
	feet.clear()
	_slope.reset()
	_gait.phase = HunterGait.START_PHASE
	for ankle: Node3D in _rig.ankles:
		var ground_point := _ground.ankle_point(ankle.global_position)
		feet.append(HunterFoot.new(ground_point, _gait.facing))


func tick(delta: float) -> void:
	_phases.bring_body_into_step(delta)
	_slope.follow(_rig.body.global_position, delta)
	_gait.foot_in_the_air = false
	for foot: HunterFoot in feet:
		if foot.swinging and not foot.is_replanting():
			_gait.foot_in_the_air = true
	_step_sound_timer = maxf(0.0, _step_sound_timer - delta)


func slope_drop() -> float:
	return _slope.hip_drop


func deepest_hip_drop() -> float:
	return HunterMotionValues.HIP_MAX_DROP + _slope.hip_drop


func hind_phase() -> float:
	return _phases.phase_of(HunterRig.LEFT)


func update(index: int, delta: float) -> void:
	var foot := feet[index]
	foot.turn_within_reach(_gait.facing)
	var other := feet[1 - index]
	var side := _step_side(index)
	var home := _home_point(side)
	var from_hip := _offset_from_hip(index)
	var turn := absf(angle_difference(foot.heading, _gait.facing))
	var outward := _gait.yaw_basis().x * HunterRig.side_sign(index)
	var legs_crossed := _gap_to_other_foot(index, foot.anchor, outward) < CROSSED_BELOW
	var phase := _phases.start_step_early(index, from_hip, legs_crossed)
	_replanter.start_if_needed(index, _rig.ankles[index].global_position, home, turn, from_hip)
	if foot.is_replanting():
		_replanter.advance(index, home, delta)
		return
	var waits_for_other := other.is_replanting() and not foot.swinging
	if _gait.movement < STANDING_BELOW and not foot.swinging:
		_stand(index, turn, delta)
	elif _is_supporting(foot, phase) or waits_for_other:
		_support_body(index, phase, delta)
	else:
		_swing(index, phase, side, delta)
	_roll_sole(foot)


func _is_supporting(foot: HunterFoot, phase: float) -> bool:
	if foot.swinging:
		return phase < _gait.support * .5
	return phase < _gait.support


func support_height() -> float:
	var height := INF
	var model := _rig.model
	var flat_position := Vector3(model.position.x, 0.0, model.position.z)
	var hips := _rig.body.global_transform * Transform3D(model.basis, flat_position)
	for index: int in feet.size():
		var foot := feet[index]
		var standing := _gait.movement < STANDING_BELOW and not foot.swinging
		if foot.is_replanting() or standing:
			continue
		var hip := hips * _rig.legs[index].position
		var horizontal := Vector2(foot.target.x - hip.x, foot.target.z - hip.z).length_squared()
		var reach := _leg_length(index) * .985
		var vertical := sqrt(maxf(.04, reach * reach - horizontal))
		var highest := foot.target.y + vertical - hip.y + _lifted_slack(index)
		height = minf(height, highest)
	var starting_to_walk := 1.0 - smoothstep(STANDING_BELOW, .35, _gait.movement)
	return height + HunterMotionValues.STANDING_SLACK * starting_to_walk


func _lifted_slack(index: int) -> float:
	var progress := _swing_progress(_phases.phase_of(index))
	if progress <= 0.0:
		return 0.0
	var released := smoothstep(0.0, .15, progress) * (1.0 - smoothstep(.5, 1.0, progress))
	return released * HunterMotionValues.LIFTED_FOOT_SLACK + maxf(_gait.quad, _gait.run)


func _leg_length(index: int) -> float:
	return _rig.knees[index].position.length() + _rig.ankles[index].position.length()


func _step_side(index: int) -> float:
	var width := lerpf(SLOW.step_width, _gait.value(&"step_width"), _gait.movement)
	return signf(_rig.legs[index].position.x) * width


func _flat_velocity() -> Vector3:
	return Vector3(_rig.body.velocity.x, 0, _rig.body.velocity.z)


func _home_point(side: float) -> Vector3:
	var yaw_basis := _gait.yaw_basis()
	var lead := _flat_velocity() * .14 - yaw_basis.z * .15 * _gait.movement
	var under_body := yaw_basis * Vector3(side, BODY.ankle_height, 0)
	return _ground.ankle_point(_rig.body.global_position + under_body + lead)


func _offset_from_hip(index: int) -> Vector2:
	var sideways := _gait.yaw_basis() * Vector3(_rig.legs[index].position.x, 0, 0)
	var offset := feet[index].anchor - (_rig.body.global_position + sideways)
	return Vector2(offset.x, offset.z)


func _stand(index: int, turn: float, delta: float) -> void:
	var foot := feet[index]
	foot.swinging = false
	if turn < .25:
		foot.turn_toward(_gait.facing, 8.0, delta)
	foot.anchor = _ground.ankle_point(_rig.ankles[index].global_position)
	foot.target = foot.anchor
	foot.pitch = 0.0


func _support_body(index: int, phase: float, delta: float) -> void:
	var foot := feet[index]
	if foot.swinging:
		_land(foot)
	_phases.realign(index, phase, delta)
	var contact := phase / _gait.support
	foot.pitch = _supporting_pitch(index, contact)
	_slide_within_reach(index)
	var load_share := smoothstep(0.0, .2, contact) * (1.0 - smoothstep(.6, 1.0, contact))
	foot.target = foot.anchor + Vector3.DOWN * _gait.moving(&"sink") * load_share


func _supporting_pitch(index: int, contact: float) -> float:
	var contact_pitch := _gait.moving(&"contact_pitch") * (1.0 - smoothstep(0.0, .18, contact))
	var timed_push := smoothstep(_gait.value(&"heel_off"), 1.0, contact)
	var trailing := _trailing_distance(index)
	var forced_push := smoothstep(HEEL_LIFTS_AT, HEEL_LIFTED_AT, trailing) * (1.0 - _gait.run)
	var push_share := maxf(timed_push, forced_push)
	var tiptoe := smoothstep(HEEL_LIFTED_AT, TIPTOE_AT, trailing) * (1.0 - _gait.run)
	var push_pitch := _gait.value(&"push_pitch") * _gait.striding() + TIPTOE_PITCH * tiptoe
	return contact_pitch * (1.0 - push_share) - push_pitch * push_share


func _trailing_distance(index: int) -> float:
	var hip := _rig.model.global_transform * _rig.legs[index].position
	var forward := -_gait.yaw_basis().z
	return (hip - feet[index].anchor).dot(forward)


func _land(foot: HunterFoot) -> void:
	foot.anchor = foot.to
	foot.swinging = false
	var can_sound := _gait.speed > .8 and _step_sound_timer <= 0.0
	if can_sound:
		stepped.emit()
		_step_sound_timer = STEP_SOUND_PAUSE


func _slide_within_reach(index: int) -> void:
	var foot := feet[index]
	var model := _rig.model
	var lowest_hip := Vector3(model.position.x, -deepest_hip_drop(), model.position.z)
	var hips := _rig.body.global_transform * Transform3D(model.basis, lowest_hip)
	var hip: Vector3 = hips * _rig.legs[index].position
	var reach := _leg_length(index) * .97
	var ankle := foot.anchor + _sole_roll(foot)
	var drop := hip.y - ankle.y
	var allowed := sqrt(maxf(reach * reach - drop * drop, .01))
	var flat := Vector2(ankle.x - hip.x, ankle.z - hip.z)
	var excess := flat.length() - allowed
	if excess > 0.0:
		var pull := flat.normalized() * excess
		foot.anchor -= Vector3(pull.x, 0.0, pull.y)


func _swing(index: int, phase: float, side: float, delta: float) -> void:
	var foot := feet[index]
	var landing := _predicted_landing(index, phase, side)
	if foot.swinging:
		foot.to = foot.to.lerp(landing, 1.0 - exp(-LANDING_CORRECTION_RATE * delta))
	else:
		foot.swinging = true
		foot.from = foot.anchor
		foot.to = landing
		foot.takeoff_pitch = foot.pitch
	foot.turn_toward(_gait.facing, 8.0, delta)
	var progress := _swing_progress(phase)
	var braked := smoothstep(0.0, 1.0, progress)
	var eased := lerpf(progress, braked, _gait.value(&"landing_brake"))
	foot.target = foot.from.lerp(foot.to, eased)
	var lift := sin(pow(progress, _gait.value(&"lift_peak")) * PI)
	foot.target.y += lift * lift * _gait.value(&"foot_lift") * _gait.movement
	var release := smoothstep(.3 * _gait.run, _gait.value(&"pitch_release"), progress)
	foot.pitch = lerpf(foot.takeoff_pitch, _gait.moving(&"contact_pitch"), release)


func _swing_progress(phase: float) -> float:
	return clampf((phase - _gait.support) / (1.0 - _gait.support), 0.0, 1.0)


func _predicted_landing(index: int, phase: float, side: float) -> Vector3:
	var remaining_time := (1.0 - phase) * _gait.cycle_distance / maxf(_gait.speed, 1.0)
	var coming_turn := _gait.turn_rate * remaining_time * (1.0 - _gait.quad)
	var turn_until_landing := clampf(coming_turn, -LARGEST_STEP_TURN, LARGEST_STEP_TURN)
	var yaw_basis := Basis(Vector3.UP, _gait.facing + turn_until_landing)
	var half_turn := Basis(Vector3.UP, turn_until_landing * .5)
	var travel := half_turn * _flat_velocity() * remaining_time
	var under_body := yaw_basis * Vector3(side, BODY.ankle_height, 0)
	var stride := _gait.cycle_distance * _gait.support * _gait.value(&"landing") * _gait.striding()
	var lean_reach := _rig.legs[index].position.y * sin(_rig.model.rotation.x)
	var landing := _rig.body.global_position + under_body
	landing += travel - yaw_basis.z * (stride - lean_reach)
	landing += _step_clear_of_other_leg(index, landing, yaw_basis)
	landing += _step_near_the_body(index, landing)
	landing += _step_clear_of_other_leg(index, landing, _gait.yaw_basis())
	return _ground.ankle_point(landing)


func _gap_to_other_foot(index: int, place: Vector3, outward: Vector3) -> float:
	return (place - feet[1 - index].anchor).dot(outward)


func _step_clear_of_other_leg(index: int, landing: Vector3, yaw_basis: Basis) -> Vector3:
	var outward := yaw_basis.x * HunterRig.side_sign(index)
	var gap := _gap_to_other_foot(index, landing, outward)
	var missing := maxf(NARROWEST_STANCE - gap, 0.0)
	return outward * missing * (1.0 - _gait.quad)


func _step_near_the_body(index: int, landing: Vector3) -> Vector3:
	var outward := _gait.yaw_basis().x * HunterRig.side_sign(index)
	var reach := (landing - _rig.body.global_position).dot(outward)
	return -outward * maxf(reach - WIDEST_STEP, 0.0) * (1.0 - _gait.quad)


func _roll_sole(foot: HunterFoot) -> void:
	foot.target += _sole_roll(foot)


func _sole_roll(foot: HunterFoot) -> Vector3:
	if foot.pitch > 0.0:
		return Vector3.UP * sin(foot.pitch) * BODY.heel_length
	var forward := -Basis(Vector3.UP, foot.heading).z
	var ahead: Vector3 = forward * (1.0 - cos(foot.pitch)) * BODY.ball_length
	var above: Vector3 = Vector3.UP * sin(-foot.pitch) * BODY.ball_length
	return ahead + above
