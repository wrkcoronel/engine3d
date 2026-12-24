class_name HunterHead
extends RefCounted

const IDLE := HunterMotionValues.IDLE
const BODY := HunterMotionValues.BODY
const TWITCH := HunterMotionValues.TWITCH
const EYE_HEIGHT := Vector3(0, 1.65, 0)
const BEHIND_THE_BACK := deg_to_rad(120.0)

var _rig: HunterRig
var _gait: HunterGait
var _twitch := Vector3.ZERO
var _twitch_target := Vector3.ZERO
var _twitch_hold := 0.0
var _side_before_behind := 0.0


func _init(rig: HunterRig, gait: HunterGait) -> void:
	_rig = rig
	_gait = gait


func reset() -> void:
	_twitch = Vector3.ZERO
	_twitch_target = Vector3.ZERO
	_twitch_hold = 0.0


func update(delta: float, look_target: Node3D, is_idle: bool) -> void:
	_update_twitch(delta, is_idle)
	var sway: float = sin(_gait.time * IDLE.head_rate) * IDLE.head_sway
	var step_roll := _gait.stance_wave() * .01 * _gait.movement
	var tilt: float = BODY.head_tilt * (1.0 - _gait.quad)
	var wanted_roll := sway - step_roll + _twitch.z + tilt
	var head := _rig.head
	head.rotation.z = lerp_angle(head.rotation.z, wanted_roll, 1.0 - exp(-25.0 * delta))
	if is_instance_valid(look_target):
		_look_at(look_target, delta)


func _update_twitch(delta: float, is_idle: bool) -> void:
	_twitch_hold -= delta
	if _twitch_hold <= 0.0:
		_twitch_target = Vector3.ZERO
		if is_idle and randf() < delta * TWITCH.chance:
			_twitch_target = Vector3(
				randf_range(-1.0, .4) * TWITCH.pitch,
				randf_range(-1.0, 1.0) * TWITCH.yaw,
				randf_range(-1.0, 1.0) * TWITCH.tilt
			)
			_twitch_hold = randf_range(TWITCH.hold_min, TWITCH.hold_max)
	_twitch = _twitch.lerp(_twitch_target, 1.0 - exp(-TWITCH.speed * delta))


func _reachable_yaw(target_yaw: float) -> float:
	var is_behind := absf(target_yaw) > BEHIND_THE_BACK
	if is_behind and _side_before_behind != 0.0:
		target_yaw = absf(target_yaw) * _side_before_behind
	else:
		_side_before_behind = signf(target_yaw)
	var chest_forward := -_rig.torso.basis.z
	var chest_yaw := atan2(-chest_forward.x, -chest_forward.z) * (1.0 - _gait.quad)
	var turn := HunterJointLimits.NECK_TURN
	var yaw := clampf(target_yaw, -BODY.head_yaw, BODY.head_yaw)
	return clampf(yaw, chest_yaw - turn, chest_yaw + turn)


func _look_at(look_target: Node3D, delta: float) -> void:
	var point := look_target.global_position
	if look_target is CharacterBody3D:
		point += EYE_HEIGHT
	var head := _rig.head
	var local_target := _rig.model.to_local(point) - head.position
	var flat_distance := Vector2(local_target.x, local_target.z).length()
	var yaw := _reachable_yaw(atan2(-local_target.x, -local_target.z))
	var pitch := clampf(atan2(local_target.y, flat_distance), -BODY.head_down, BODY.head_up)
	var urgency := 10.0 + 20.0 * minf(_twitch.length() * 4.0, 1.0)
	var smoothing := 1.0 - exp(-urgency * delta)
	head.rotation.y = lerp_angle(head.rotation.y, yaw + _twitch.y, smoothing)
	head.rotation.x = lerp_angle(head.rotation.x, pitch + _twitch.x, smoothing)
