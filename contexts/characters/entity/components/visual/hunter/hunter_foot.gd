class_name HunterFoot
extends RefCounted

const NOT_REPLANTING := -1.0

var swinging := false
var anchor := Vector3.ZERO
var from := Vector3.ZERO
var to := Vector3.ZERO
var heading := 0.0
var target := Vector3.ZERO
var pitch := 0.0
var takeoff_pitch := 0.0
var replant := NOT_REPLANTING
var phase_offset := 0.0


func _init(ground_point: Vector3, facing: float) -> void:
	anchor = ground_point
	from = ground_point
	to = ground_point
	target = ground_point
	heading = facing


func is_replanting() -> bool:
	return replant >= 0.0


func is_planted() -> bool:
	return not swinging and not is_replanting()


func turn_within_reach(facing: float) -> void:
	var limit := HunterJointLimits.FOOT_TURN
	var behind := angle_difference(facing, heading)
	heading = facing + clampf(behind, -limit, limit)


func turn_toward(facing: float, rate: float, delta: float) -> void:
	heading = lerp_angle(heading, facing, 1.0 - exp(-rate * delta))
