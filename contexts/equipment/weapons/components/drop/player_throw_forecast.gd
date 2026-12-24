class_name PlayerThrowForecast
extends RefCounted

const STEP_SECONDS := 1.0 / 30.0
const MOST_STEPS := 150
const SLIDES_PER_STEP := 4
const FLOOR_NORMAL := 0.7
const STOPPED_SPEED := 0.05

var _body: PhysicsBody3D
var _place: Transform3D
var _velocity: Vector3
var _touched_ground := false


func _init(body: PhysicsBody3D, throw_velocity: Vector3) -> void:
	_body = body
	_place = body.global_transform
	_velocity = throw_velocity


func stopping_point() -> Vector3:
	for step: int in MOST_STEPS:
		_velocity.y -= PlayerCaptivity.FALL_GRAVITY * STEP_SECONDS
		if _touched_ground:
			_brake()
		_move()
		if _touched_ground and _flat_speed() < STOPPED_SPEED:
			break
	return _place.origin


func _brake() -> void:
	var flat_velocity := Vector2(_velocity.x, _velocity.z)
	flat_velocity = flat_velocity.move_toward(
		Vector2.ZERO, PlayerCaptivity.GROUND_FRICTION * STEP_SECONDS
	)
	_velocity = Vector3(flat_velocity.x, _velocity.y, flat_velocity.y)


func _flat_speed() -> float:
	return Vector2(_velocity.x, _velocity.z).length()


func _move() -> void:
	var motion := _velocity * STEP_SECONDS
	for slide: int in SLIDES_PER_STEP:
		var obstacle := KinematicCollision3D.new()
		if not _body.test_move(_place, motion, obstacle):
			_place.origin += motion
			return
		var normal := obstacle.get_normal()
		_place.origin += obstacle.get_travel()
		motion = obstacle.get_remainder().slide(normal)
		if normal.y > FLOOR_NORMAL:
			_touched_ground = true
			_velocity.y = 0.0
		else:
			_velocity = _velocity.slide(normal)
