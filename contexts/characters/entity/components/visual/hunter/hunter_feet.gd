class_name HunterFeet
extends RefCounted

signal stepped

const SLOW := HunterMotionValues.SLOW
const BODY := HunterMotionValues.BODY
const STANDING_BELOW := .025
const STEP_SOUND_PAUSE := .08

var feet: Array[HunterFoot] = []

var _rig: HunterRig
var _gait: HunterGait
var _ground: HunterGround
var _phases: HunterFootPhases
var _replanter: HunterFootReplant
var _step_sound_timer := 0.0


func _init(rig: HunterRig, gait: HunterGait, ground: HunterGround) -> void:
	_rig = rig
	_gait = gait
	_ground = ground
	_phases = HunterFootPhases.new(gait, feet)
	_replanter = HunterFootReplant.new(gait, feet, _phases)


func reset() -> void:
	feet.clear()
	_gait.phase = HunterGait.START_PHASE
	for ankle: Node3D in _rig.ankles:
		var ground_point := _ground.ankle_point(ankle.global_position)
		feet.append(HunterFoot.new(ground_point, _gait.facing))


func tick(delta: float) -> void:
	_step_sound_timer = maxf(0.0, _step_sound_timer - delta)


func hind_phase() -> float:
	return _phases.phase_of(HunterRig.LEFT)


func update(index: int, delta: float) -> void:
	var foot := feet[index]
	var other := feet[1 - index]
	var side := _step_side(index)
	var home := _home_point(side)
	var from_hip := _offset_from_hip(index)
	var turn := absf(angle_difference(foot.heading, _gait.facing))
	var phase := _phases.start_step_early(index, from_hip)
	_replanter.start_if_needed(index, _rig.ankles[index].global_position, home, turn, from_hip)
	if foot.is_replanting():
		_replanter.advance(index, home, delta)
		return
	var waits_for_other := other.is_replanting() and not foot.swinging
	if _gait.movement < STANDING_BELOW:
		_stand(index, turn, delta)
	elif phase < _gait.support or waits_for_other:
		_support_body(index, phase, delta)
	else:
		_swing(index, phase, side, delta)
	_roll_sole(foot)


func support_height() -> float:
	var height := INF
	var model := _rig.model
	var flat_position := Vector3(model.position.x, 0.0, model.position.z)
	var hips := _rig.body.global_transform * Transform3D(model.basis, flat_position)
	for index: int in feet.size():
		var foot := feet[index]
		var lifted := foot.is_replanting() or _phases.phase_of(index) >= _gait.support
		if lifted or _gait.movement < STANDING_BELOW:
			continue
		var hip := hips * _rig.legs[index].position
		var horizontal := Vector2(foot.target.x - hip.x, foot.target.z - hip.z).length_squared()
		var reach := _leg_length(index) * .985
		var vertical := sqrt(maxf(.04, reach * reach - horizontal))
		height = minf(height, foot.target.y + vertical - hip.y)
	return height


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
	_slide_within_reach(index)
	foot.target = foot.anchor
	_phases.realign(index, phase, delta)
	var contact := phase / _gait.support
	var contact_pitch := _gait.moving(&"contact_pitch") * (1.0 - smoothstep(0.0, .18, contact))
	var push_share := smoothstep(_gait.value(&"heel_off"), 1.0, contact)
	foot.pitch = contact_pitch - _gait.moving(&"push_pitch") * push_share


func _land(foot: HunterFoot) -> void:
	foot.anchor = foot.to
	foot.swinging = false
	var can_sound := _gait.speed > .8 and _step_sound_timer <= 0.0
	if can_sound and _rig.body.is_on_floor():
		stepped.emit()
		_step_sound_timer = STEP_SOUND_PAUSE


func _slide_within_reach(index: int) -> void:
	var foot := feet[index]
	var model := _rig.model
	var lowest_hip := Vector3(model.position.x, -HunterMotionValues.HIP_MAX_DROP, model.position.z)
	var hips := _rig.body.global_transform * Transform3D(model.basis, lowest_hip)
	var hip: Vector3 = hips * _rig.legs[index].position
	var reach := _leg_length(index) * .97
	var drop := hip.y - foot.anchor.y
	var allowed := sqrt(maxf(reach * reach - drop * drop, .01))
	var flat := Vector2(foot.anchor.x - hip.x, foot.anchor.z - hip.z)
	if flat.length() > allowed:
		flat = flat.normalized() * allowed
		foot.anchor = Vector3(hip.x + flat.x, foot.anchor.y, hip.z + flat.y)


func _swing(index: int, phase: float, side: float, delta: float) -> void:
	var foot := feet[index]
	var landing := _predicted_landing(index, phase, side)
	if foot.swinging:
		foot.to = foot.to.lerp(landing, 1.0 - exp(-8.0 * delta))
	else:
		foot.swinging = true
		foot.from = foot.anchor
		foot.to = landing
	foot.turn_toward(_gait.facing, 8.0, delta)
	var progress := clampf((phase - _gait.support) / (1.0 - _gait.support), 0.0, 1.0)
	var eased := lerpf(progress, smoothstep(0.0, 1.0, progress), lerpf(.5, 1.0, _gait.run))
	foot.target = foot.from.lerp(foot.to, eased)
	var lift := sin(pow(progress, _gait.value(&"lift_peak")) * PI)
	var rounded_lift := lerpf(lift, lift * lift, _gait.run)
	foot.target.y += rounded_lift * _gait.value(&"foot_lift") * _gait.movement
	foot.pitch = lerpf(
		-_gait.value(&"push_pitch") * _gait.movement,
		_gait.moving(&"contact_pitch"),
		smoothstep(.3, .95, progress)
	)


func _predicted_landing(index: int, phase: float, side: float) -> Vector3:
	var remaining_time := (1.0 - phase) * _gait.cycle_distance / maxf(_gait.speed, 1.0)
	var yaw_basis := _gait.yaw_basis()
	var under_body := yaw_basis * Vector3(side, BODY.ankle_height, 0)
	var stride := _gait.cycle_distance * _gait.support * _gait.value(&"landing") * _gait.movement
	var lean_reach := _rig.legs[index].position.y * sin(_rig.model.rotation.x)
	var landing := _rig.body.global_position + under_body
	landing += _flat_velocity() * remaining_time - yaw_basis.z * (stride - lean_reach)
	return _ground.ankle_point(landing)


func _roll_sole(foot: HunterFoot) -> void:
	if foot.pitch > 0.0:
		foot.target.y += sin(foot.pitch) * BODY.heel_length
		return
	var forward := -Basis(Vector3.UP, foot.heading).z
	foot.target += (
		forward * (1.0 - cos(foot.pitch)) * BODY.ball_length
		+ Vector3.UP * sin(-foot.pitch) * BODY.ball_length
	)
