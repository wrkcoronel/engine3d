extends RefCounted

signal footstep

enum State { IDLE, WALK, RUN, ATTACK }
enum Attack { RIGHT_SWEEP, LEFT_SWEEP, OVERHEAD }

const IDLE := HunterMotionValues.IDLE
const BODY := HunterMotionValues.BODY
const QUAD := HunterMotionValues.QUAD

var facing := 0.0
var attack_time := -1.0
var attack_kind := Attack.RIGHT_SWEEP
var attack_windup := 0.4
var staggered := false
var walk_speed := 3.0
var run_speed := 7.4
var look_target: Node3D
var state := State.IDLE

var _rig: HunterRig
var _gait := HunterGait.new()
var _feet: HunterFeet
var _upper_body: HunterUpperBody
var _front_paws: HunterFrontPaws
var _head: HunterHead
var _stutter: HunterStutter


func _init(hunter: CharacterBody3D, target: Node3D, ignored_bodies: Array[RID]) -> void:
	look_target = target
	_rig = HunterRig.new(hunter)
	var ground := HunterGround.new(hunter, ignored_bodies)
	_feet = HunterFeet.new(_rig, _gait, ground)
	_feet.stepped.connect(footstep.emit)
	_upper_body = HunterUpperBody.new(_rig, _gait)
	_front_paws = HunterFrontPaws.new(_rig, _gait, ground)
	_head = HunterHead.new(_rig, _gait)
	_stutter = HunterStutter.new(_rig.upper_nodes())
	facing = _rig.model.rotation.y
	_gait.facing = facing
	_feet.reset()


func update(delta: float, speed: float) -> void:
	_rig.relax_wrists()
	_stutter.restore_live_pose()
	_gait.facing = facing
	_feet.tick(delta)
	_gait.advance(delta, speed, walk_speed, run_speed, staggered)
	state = _current_state()
	_gait.advance_stride(delta, _is_attacking())
	var strike := _strike_pose()
	_place_hips(strike)
	for index: int in _rig.legs.size():
		_feet.update(index, delta)
	_place_hip_height(strike, delta)
	for index: int in _rig.legs.size():
		HunterLimbSolver.solve_leg(_rig, index, _feet.feet[index])
	_upper_body.update(strike, _striking_arm())
	_front_paws.update(delta, _feet.hind_phase())
	_head.update(delta, look_target, state == State.IDLE)
	_stutter.update(delta, state == State.ATTACK, _gait.run)


func reset_pose() -> void:
	_front_paws.forget_arm_solution()
	_rig.reset(facing)
	_gait.facing = facing
	_gait.reset()
	attack_time = -1.0
	state = State.IDLE
	_head.reset()
	_stutter.reset()
	_feet.reset()


func _is_attacking() -> bool:
	return attack_time >= 0.0


func _current_state() -> State:
	if _is_attacking():
		return State.ATTACK
	if _gait.movement < .1:
		return State.IDLE
	if _gait.run > .5:
		return State.RUN
	return State.WALK


func _striking_arm() -> int:
	if attack_kind == Attack.LEFT_SWEEP:
		return HunterRig.LEFT
	return HunterRig.RIGHT


func _strike_pose() -> HunterStrikePose:
	if not _is_attacking():
		return HunterStrikePose.at_rest()
	if attack_kind == Attack.OVERHEAD:
		return HunterStrikePose.overhead(attack_time, attack_windup)
	var mirrored := attack_kind == Attack.LEFT_SWEEP
	return HunterStrikePose.sweep(attack_time, attack_windup, mirrored)


func _place_hips(strike: HunterStrikePose) -> void:
	var model := _rig.model
	var body_lean: float = _gait.value(&"lean") - _gait.acceleration_lean * BODY.acceleration_lean
	var lean := body_lean * _gait.movement * (1.0 - _gait.quad)
	var pitch := lerp_angle(model.rotation.x, lean, _gait.smoothing)
	var yaw := facing - _gait.pelvis_twist() + strike.yaw * .25
	model.rotation = Vector3(pitch, yaw, 0.0)
	var step_sway := -_gait.stance_wave() * _gait.value(&"sway") * _gait.movement
	var idle_sway: float = _gait.weight_shift() * IDLE.shift * _gait.idle()
	var sway := _gait.yaw_basis().x * (step_sway + idle_sway)
	model.position.x = sway.x
	model.position.z = sway.z


func _place_hip_height(strike: HunterStrikePose, delta: float) -> void:
	var model := _rig.model
	var bob := cos(_gait.phase * 2.0 - TAU * _gait.support) * _gait.value(&"bob")
	var breathing: float = sin(_gait.time * IDLE.hip_rate) * IDLE.hip_bob * _gait.idle()
	var wanted := (_gait.value(&"hip_drop") + bob) * _gait.movement + breathing
	wanted += strike.drop - BODY.flinch_drop * _gait.flinch - QUAD.hip_drop * _gait.quad
	var eased := lerpf(model.position.y, wanted, 1.0 - exp(-18.0 * delta))
	var lowest_quad: float = QUAD.hip_drop + .2
	var lowest := -lerpf(HunterMotionValues.HIP_MAX_DROP, lowest_quad, _gait.quad)
	model.position.y = maxf(lowest, minf(eased, _feet.support_height()))
