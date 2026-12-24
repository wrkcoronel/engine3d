class_name LampFlicker
extends RefCounted

const RISE_SPEED := 4.0
const CALM_SPEED := 0.8
const CALM_ENOUGH := 0.001
const BLACKOUT := 0.85
const OFF_BRIGHTNESS := 0.03
const NEAREST_THREAT := 5.0
const FARTHEST_THREAT := 16.0

var _trouble := 0.0
var _threat := 0.0
var _time := 0.0


func _init(start_time: float) -> void:
	_time = start_time


static func threat_at(distance: float) -> float:
	return clampf(inverse_lerp(FARTHEST_THREAT, NEAREST_THREAT, distance), 0.0, 1.0)


func sense(distance: float) -> void:
	_threat = maxf(_threat, threat_at(distance))


func brightness_after(delta: float) -> float:
	var speed := CALM_SPEED
	if _threat > _trouble:
		speed = RISE_SPEED
	_trouble = move_toward(_trouble, _threat, delta * speed)
	_threat = 0.0
	if _trouble <= CALM_ENOUGH:
		return 1.0
	_time += delta * lerpf(6.0, 22.0, _trouble)
	if _is_failing():
		return OFF_BRIGHTNESS
	return lerpf(1.0, 0.55, _trouble)


func _is_failing() -> bool:
	if _trouble > BLACKOUT:
		return true
	var wobble := sin(_time * 1.7) + sin(_time * 3.1 + 1.3) + sin(_time * 7.9)
	return wobble < lerpf(-3.0, 1.4, _trouble)
