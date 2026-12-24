class_name HunterFootSlope
extends RefCounted

const REACH_AHEAD := .7
const REACH_BEHIND := .9
const DEEPEST_DROP := .16
const FOLLOW_RATE := 7.0

var hip_drop := 0.0

var _gait: HunterGait
var _ground: HunterGround


func _init(gait: HunterGait, ground: HunterGround) -> void:
	_gait = gait
	_ground = ground


func reset() -> void:
	hip_drop = 0.0


func follow(body_position: Vector3, delta: float) -> void:
	var forward := -_gait.yaw_basis().z
	var fall_ahead := _fall_at(body_position, forward * REACH_AHEAD)
	var fall_behind := _fall_at(body_position, -forward * REACH_BEHIND)
	var deepest_fall := clampf(maxf(fall_ahead, fall_behind), 0.0, DEEPEST_DROP)
	var wanted := deepest_fall * _gait.striding() * (1.0 - _gait.quad)
	hip_drop = lerpf(hip_drop, wanted, 1.0 - exp(-FOLLOW_RATE * delta))


func _fall_at(body_position: Vector3, offset: Vector3) -> float:
	var ankle := _ground.ankle_point(body_position + offset)
	var ground_height := ankle.y - HunterMotionValues.BODY.ankle_height
	return body_position.y - ground_height
