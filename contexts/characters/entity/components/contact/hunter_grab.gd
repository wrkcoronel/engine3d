class_name HunterGrab
extends EntityContact

const TURN_SPEED := 14.0
const LUNGE_DISTANCE := 0.35
const HAND_SETTLES := 0.2
const HAND_ARRIVES := 0.2

var _entity: CharacterBody3D
var _rig: PlayerRig
var _style: HunterThrowStyle
var _throw_path: HunterThrowPath
var _time := 0.0
var _facing := 0.0
var _first_facing := 0.0
var _start_place := Vector3.ZERO
var _hand_drift := Vector3.ZERO
var _missing_reach := Vector3.ZERO


func begin(entity: CharacterBody3D, rig: PlayerRig) -> void:
	_entity = entity
	_rig = rig
	var toward_player := rig.body.global_position - entity.global_position
	_first_facing = atan2(-toward_player.x, -toward_player.z)
	_facing = _first_facing
	_start_place = _to_hunter_space(neck_of(rig))
	_missing_reach = hand_target - neck_of(rig)
	rig.body.add_collision_exception_with(entity)
	_choose_throw()


func finish() -> void:
	if is_instance_valid(_rig) and is_instance_valid(_rig.body) and is_instance_valid(_entity):
		_rig.body.remove_collision_exception_with(_entity)


func show_gripping_arm(wrist: Vector3, elbow: Vector3) -> void:
	if not is_instance_valid(_rig) or not _rig.captivity.is_held():
		return
	var shown_eyes := _rig.camera.get_global_transform_interpolated().origin
	_rig.captivity.grip_point = shown_eyes + Vector3.DOWN * EYES_ABOVE_NECK
	_rig.captivity.grip_wrist = wrist
	_rig.captivity.grip_elbow = elbow


func advance(delta: float) -> bool:
	var previous_time := _time
	_time += delta
	_turn(delta)
	_step(previous_time, delta)
	_pose_torso()
	_pose_arms()
	if _time < HunterGrabMoves.WHIP_END:
		_hold_player()
	else:
		_follow_through(previous_time < HunterGrabMoves.WHIP_END)
	return _time >= HunterGrabMoves.RECOVER_END


func _choose_throw() -> void:
	var closing := _travel_until(HunterGrabMoves.CLAMP_END)
	var hunter_place := _entity.global_position + _in_world(closing)
	var possible := _rig.captivity.possible_throws()
	_throw_path = HunterThrowPath.choose(_rig.body, hunter_place, _first_facing, possible)
	_style = HunterThrowStyle.of(_throw_path.throw_style)
	_rig.captivity.plan_throw(_throw_path.throw_style)


func _hold_player() -> void:
	var neck := HunterGrabMoves.neck_place(_style, _time, _start_place)
	neck += HunterGrabMoves.hanging_sway(_time)
	var eyes := neck + Vector3.UP * EYES_ABOVE_NECK
	var look := HunterGrabMoves.look_place(_style, _time, eyes)
	var arrived := smoothstep(0.0, HAND_ARRIVES, _time)
	hand_target = neck_of(_rig) + _missing_reach * (1.0 - arrived)
	hand_weight = 1.0
	hand_turn = 1.0
	var captivity := _rig.captivity
	captivity.hold(_to_world(eyes), _to_world(look), HunterGrabMoves.struggle(_time))
	captivity.tilt = HunterGrabMoves.camera_tilt(_style, _time)
	captivity.progress = _time / HunterGrabMoves.WHIP_END


func _follow_through(is_letting_go: bool) -> void:
	var planned_hand := _to_world(HunterGrabBody.empty_hand_place(_style, _time))
	if is_letting_go:
		_hand_drift = neck_of(_rig) - planned_hand
	var release := HunterGrabMoves.WHIP_END
	var settled := smoothstep(release, release + HAND_SETTLES, _time)
	hand_target = planned_hand + _hand_drift * (1.0 - settled)
	hand_is_empty = true
	hand_weight = HunterGrabBody.empty_hand_weight(_time)
	hand_turn = HunterGrabBody.empty_hand_turn(_time)
	if is_letting_go:
		_rig.captivity.throw_away(_throw_path.velocity())


func _pose_torso() -> void:
	var torso_time := HunterGrabBody.torso_time(_time)
	chest_yaw = HunterGrabBody.torso_value(_style.chest_yaws, torso_time)
	chest_pitch = HunterGrabBody.torso_value(_style.chest_pitches, torso_time)
	chest_roll = HunterGrabBody.torso_value(_style.chest_rolls, torso_time)
	hip_drop = HunterGrabBody.torso_value(_style.hip_drops, _time)


func _pose_arms() -> void:
	finger_curl = HunterGrabBody.finger_curl(_time)
	elbow_direction = _in_world(HunterGrabBody.elbow_direction(_style, _time))
	other_hand_target = _to_world(HunterGrabBody.other_hand_place(_style, _time))
	other_elbow_direction = _in_world(HunterGrabBody.other_elbow_direction(_style, _time))
	other_hand_weight = HunterGrabBody.other_hand_weight(_time)


func _turn(delta: float) -> void:
	var turned := smoothstep(HunterGrabMoves.HOLD_END, HunterGrabMoves.LOAD_END, _time)
	_facing = lerp_angle(_first_facing, _throw_path.facing, turned)
	var easing := 1.0 - exp(-TURN_SPEED * delta)
	_entity.rotation.y = lerp_angle(_entity.rotation.y, _facing, easing)


func _step(previous_time: float, delta: float) -> void:
	var step := _travel_until(_time) - _travel_until(previous_time)
	_entity.velocity = _in_world(step) / delta
	if not step.is_zero_approx():
		_entity.move_and_slide()


func _travel_until(time: float) -> Vector3:
	var closing := _start_place - HunterGrabMoves.CLAMP_PLACE
	closing.y = 0.0
	closing *= smoothstep(0.0, HunterGrabMoves.CLAMP_END, time)
	var lunge := smoothstep(HunterGrabMoves.LOAD_END, HunterGrabMoves.EXTEND_END, time)
	return closing + Vector3.BACK * LUNGE_DISTANCE * lunge


func _in_world(direction: Vector3) -> Vector3:
	return to_world(Vector3.ZERO, _facing, direction)


func _to_world(place: Vector3) -> Vector3:
	return to_world(_entity.global_position, _facing, place)


func _to_hunter_space(point: Vector3) -> Vector3:
	var local := Basis(Vector3.UP, -_facing) * (point - _entity.global_position)
	return Vector3(local.x, local.y, -local.z)
