class_name HunterFrontPaws
extends RefCounted

const QUAD := HunterMotionValues.QUAD
const BODY := HunterMotionValues.BODY
const STANDING_BELOW := .01
const PHASE_CATCH_UP := .8

var _rig: HunterRig
var _gait: HunterGait
var _ground: HunterGround
var _arm_solver: HunterArmSolver
var _phase := 0.0
var _is_down := false
var _paws: Array[HunterPaw] = [HunterPaw.new(), HunterPaw.new()]


func _init(rig: HunterRig, gait: HunterGait, ground: HunterGround) -> void:
	_rig = rig
	_gait = gait
	_ground = ground
	_arm_solver = HunterArmSolver.new(rig)


func forget_arm_solution() -> void:
	_arm_solver.forget()


func update(delta: float, hind_phase: float) -> void:
	if _gait.quad < STANDING_BELOW:
		_is_down = false
		for paw: HunterPaw in _paws:
			paw.ready = false
		return
	_follow_hind_legs(hind_phase, delta)
	for index: int in _paws.size():
		var phase := fposmod(_phase - QUAD.front_lead - index * QUAD.front_lag, 1.0)
		var contact := _contact_point(index, phase)
		var wrist_lift: float = QUAD.wrist_height - BODY.ankle_height
		_arm_solver.solve(index, contact + Vector3.UP * wrist_lift, _gait.quad)
		_turn_paw(index, phase)


func _follow_hind_legs(hind_phase: float, delta: float) -> void:
	if not _is_down:
		_is_down = true
		_phase = hind_phase
		_arm_solver.forget()
		return
	_phase += _gait.speed * delta / _gait.cycle_distance
	var error := wrapf(hind_phase - _phase, -.5, .5)
	var largest_step := PHASE_CATCH_UP * delta
	_phase += clampf(error, -largest_step, largest_step)


func _contact_point(index: int, phase: float) -> Vector3:
	var paw := _paws[index]
	var shoulder: Vector3 = _rig.model.global_transform * _rig.arms[index].position
	var below := Vector3(shoulder.x, _rig.body.global_position.y, shoulder.z)
	var landing := _ground.ankle_point(below - _gait.yaw_basis().z * QUAD.reach)
	if not paw.ready:
		paw.anchor = landing
		paw.swinging = false
		paw.ready = true
	if phase >= _gait.support:
		return _swing_point(paw, below, landing, _swing_progress(phase))
	if paw.swinging:
		paw.anchor = landing
		paw.swinging = false
	return paw.anchor


func _swing_point(paw: HunterPaw, below: Vector3, landing: Vector3, progress: float) -> Vector3:
	if not paw.swinging:
		paw.swinging = true
		paw.takeoff = _gait.yaw_basis().inverse() * (paw.anchor - below)
	var takeoff := below + _gait.yaw_basis() * paw.takeoff
	var contact := takeoff.lerp(landing, smoothstep(0.0, 1.0, progress))
	contact += Vector3.UP * sin(progress * PI) * QUAD.hand_lift
	return contact


func _swing_progress(phase: float) -> float:
	return clampf((phase - _gait.support) / (1.0 - _gait.support), 0.0, 1.0)


func _turn_paw(index: int, phase: float) -> void:
	var wrist := _rig.wrists[index]
	if wrist == null:
		return
	var fold := 0.0
	if phase >= _gait.support:
		fold = sin(_swing_progress(phase) * PI) * .5
	var orientation := _gait.yaw_basis() * Basis(Vector3.RIGHT, QUAD.paw_pitch - fold)
	var local_basis := _rig.elbows[index].global_basis.inverse() * orientation
	var wanted_turn := local_basis.get_rotation_quaternion()
	var local_rotation := HunterJointLimits.limited_turn(wanted_turn, HunterJointLimits.WRIST_BEND)
	wrist.quaternion = Quaternion.IDENTITY.slerp(local_rotation, _gait.quad)
