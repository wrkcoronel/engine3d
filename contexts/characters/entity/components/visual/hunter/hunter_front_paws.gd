class_name HunterFrontPaws
extends RefCounted

const QUAD := HunterMotionValues.QUAD
const BODY := HunterMotionValues.BODY
const STANDING_BELOW := .01

var _rig: HunterRig
var _gait: HunterGait
var _ground: HunterGround
var _arm_solver: HunterArmSolver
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
		for paw: HunterPaw in _paws:
			paw.ready = false
		return
	for index: int in _paws.size():
		var phase := fposmod(hind_phase - QUAD.front_lead - index * QUAD.front_lag, 1.0)
		var contact := _contact_point(index, phase, delta)
		var wrist_lift: float = QUAD.wrist_height - BODY.ankle_height
		_arm_solver.solve(index, contact + Vector3.UP * wrist_lift, _gait.quad)
		_turn_paw(index, phase)


func _contact_point(index: int, phase: float, delta: float) -> Vector3:
	var paw := _paws[index]
	var shoulder: Vector3 = _rig.model.global_transform * _rig.arms[index].position
	var below := Vector3(shoulder.x, _rig.body.global_position.y, shoulder.z)
	var forward_reach := _gait.yaw_basis().z * QUAD.reach
	if not paw.ready:
		paw.anchor = _ground.ankle_point(below - forward_reach)
		paw.swinging = false
		paw.ready = true
	if phase < _gait.support:
		if paw.swinging:
			paw.anchor = paw.to
			paw.swinging = false
		return paw.anchor
	var remaining := (1.0 - phase) * _gait.cycle_distance / maxf(_gait.speed, 1.0)
	var velocity := Vector3(_rig.body.velocity.x, 0.0, _rig.body.velocity.z)
	var landing := _ground.ankle_point(below + velocity * remaining - forward_reach)
	return _swing_point(paw, landing, _swing_progress(phase), delta)


func _swing_point(paw: HunterPaw, landing: Vector3, progress: float, delta: float) -> Vector3:
	if paw.swinging:
		paw.to = paw.to.lerp(landing, 1.0 - exp(-8.0 * delta))
	else:
		paw.swinging = true
		paw.from = paw.anchor
		paw.to = landing
	var contact := paw.from.lerp(paw.to, smoothstep(.1, .9, progress))
	contact += Vector3.UP * sin(progress * PI) * QUAD.hand_lift
	contact += _gait.yaw_basis().z * sin(progress * TAU) * QUAD.paw_retract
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
	var local_rotation := local_basis.get_rotation_quaternion()
	wrist.quaternion = Quaternion.IDENTITY.slerp(local_rotation, _gait.quad)
