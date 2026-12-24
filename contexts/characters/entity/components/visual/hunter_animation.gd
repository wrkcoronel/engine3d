extends RefCounted

signal footstep

enum State { IDLE, WALK, RUN, ATTACK }
enum Attack { RIGHT_SWEEP, LEFT_SWEEP, OVERHEAD }

const IDLE := HunterMotionValues.IDLE
const BODY := HunterMotionValues.BODY
const QUAD := HunterMotionValues.QUAD
const FALL := HunterMotionValues.FALL
const TURN := HunterMotionValues.TURN

var facing := 0.0
var attack_time := -1.0
var attack_kind := Attack.RIGHT_SWEEP
var attack_windup := 0.4
var staggered := false
var is_rushing := false
var walk_speed := 3.0
var run_speed := 7.4
var look_target: Node3D
var state := State.IDLE
var contact: EntityContact

var _rig: HunterRig
var _gait := HunterGait.new()
var _feet: HunterFeet
var _upper_body: HunterUpperBody
var _front_paws: HunterFrontPaws
var _head: HunterHead
var _stutter: HunterStutter
var _grip: HunterGrip
var _needs_footing := true


func _init(hunter: CharacterBody3D, target: Node3D, ignored_bodies: Array[RID]) -> void:
	look_target = target
	_rig = HunterRig.new(hunter)
	var ground := HunterGround.new(hunter, ignored_bodies)
	_feet = HunterFeet.new(_rig, _gait, ground)
	_feet.stepped.connect(footstep.emit)
	_upper_body = HunterUpperBody.new(_rig, _gait)
	_front_paws = HunterFrontPaws.new(_rig, _gait, ground)
	_head = HunterHead.new(_rig, _gait)
	_grip = HunterGrip.new(_rig)
	_stutter = HunterStutter.new(_rig.upper_nodes())
	facing = _rig.model.rotation.y
	_gait.facing = facing
	_feet.reset()


func update(delta: float, speed: float) -> void:
	_rig.relax_wrists()
	_stutter.restore_live_pose()
	if _needs_footing:
		_stand_on_new_place()
	_turn_body(delta)
	_feet.tick(delta)
	_gait.advance(delta, speed, walk_speed, run_speed, staggered)
	state = _current_state()
	_gait.is_rushing = is_rushing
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
	_grip.update(contact)
	_head.update(delta, look_target, state == State.IDLE)
	_stutter.update(delta, state == State.ATTACK, _gait.movement)


func reset_pose() -> void:
	_front_paws.forget_arm_solution()
	_rig.reset(facing)
	_gait.facing = facing
	_gait.reset()
	attack_time = -1.0
	state = State.IDLE
	_needs_footing = true
	_head.reset()
	_stutter.reset()
	_feet.reset()


func show_gripping_arm() -> void:
	if contact == null:
		return
	var shown_model := _rig.model.get_global_transform_interpolated()
	var to_shown := shown_model * _rig.model.global_transform.affine_inverse()
	var wrist := to_shown * _rig.wrists[HunterRig.RIGHT].global_position
	var elbow := to_shown * _rig.elbows[HunterRig.RIGHT].global_position
	contact.show_gripping_arm(wrist, elbow)


func _stand_on_new_place() -> void:
	_needs_footing = false
	_gait.facing = facing
	_rig.model.rotation.y = facing
	_gait.reset()
	_feet.reset()


func _turn_body(delta: float) -> void:
	var fastest_turn: float = TURN.contact if _is_attacking() else TURN.free
	var largest_turn := fastest_turn * delta
	var missing := angle_difference(_gait.facing, facing)
	_gait.facing += clampf(missing, -largest_turn, largest_turn)


func _is_attacking() -> bool:
	return attack_time >= 0.0 or contact != null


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
	if contact != null:
		return HunterStrikePose.leaning(
			contact.chest_pitch, contact.chest_yaw, contact.chest_roll, contact.hip_drop
		)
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
	var yaw := _gait.facing - _gait.pelvis_twist() + strike.yaw * .25
	var pelvis_roll := -_gait.stance_wave() * _gait.moving(&"pelvis_roll") * (1.0 - _gait.quad)
	model.rotation = Vector3(pitch, yaw, pelvis_roll)
	var roll_shift := sin(pelvis_roll) * _rig.legs[HunterRig.LEFT].position.y
	var step_sway := roll_shift - _gait.stance_wave() * _gait.moving(&"sway")
	var idle_sway: float = _gait.weight_shift() * IDLE.shift * _gait.idle()
	var sway := _gait.yaw_basis().x * (step_sway + idle_sway)
	model.position.x = sway.x
	model.position.z = sway.z


func _place_hip_height(strike: HunterStrikePose, delta: float) -> void:
	var model := _rig.model
	var breathing: float = sin(_gait.time * IDLE.hip_rate) * IDLE.hip_bob * _gait.idle()
	var walking_height := _gait.value(&"hip_drop") * _gait.striding()
	var wanted := walking_height + _gait.hip_bob() * _gait.movement + breathing
	wanted -= _feet.slope_drop()
	wanted += strike.drop - BODY.flinch_drop * _gait.flinch - QUAD.hip_drop * _gait.quad
	var reachable := _feet.support_height()
	var full_leg_margin := HunterMotionValues.LEG_MARGIN * _gait.movement
	wanted = minf(wanted, reachable - full_leg_margin)
	var eased := lerpf(model.position.y, wanted, 1.0 - exp(-18.0 * delta))
	var lowest_quad: float = QUAD.hip_drop + .2
	var lowest := -lerpf(_feet.deepest_hip_drop(), lowest_quad, _gait.quad)
	var fastest_fall: float = lerpf(FALL.walk, FALL.run, maxf(_gait.run, _gait.quad))
	var lowest_this_frame := model.position.y - fastest_fall * delta
	model.position.y = maxf(maxf(lowest, lowest_this_frame), minf(eased, reachable))
