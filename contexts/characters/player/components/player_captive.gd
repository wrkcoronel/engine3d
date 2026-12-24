class_name PlayerCaptive
extends RefCounted

const SHORTEST_FLIGHT := 0.15
const LONGEST_FLIGHT := 2.5
const DOWN_SECONDS := 1.0
const RISE_SECONDS := {
	PlayerCaptivity.Landing.FACE_DOWN: 1.3,
	PlayerCaptivity.Landing.FACE_UP: 2.1,
	PlayerCaptivity.Landing.LEFT_SIDE: 1.7,
	PlayerCaptivity.Landing.RIGHT_SIDE: 1.7,
}
const HARD_HIT_SPEED := 2.5

var _state := PlayerCaptivity.State.FREE
var _state_time := 0.0
var _hit_something := false
var _view := CaptiveView.new()


func step(
	body: CharacterBody3D, head: Node3D, camera: Camera3D, captivity: PlayerCaptivity, delta: float
) -> void:
	if captivity.state != _state:
		_enter(body, head, captivity)
	_state_time += delta
	var shake := 0.0
	match _state:
		PlayerCaptivity.State.HELD:
			_be_held(body, head, captivity, delta)
			shake = captivity.struggle
		PlayerCaptivity.State.FLYING:
			_fly(body, head, captivity, delta)
		PlayerCaptivity.State.DOWN:
			_lie_down(body, head, captivity, delta)
		PlayerCaptivity.State.RISING:
			_rise(body, head, captivity, delta)
			shake = CaptiveView.effort(captivity.progress, captivity.roll_share)
	if captivity.is_active():
		_view.apply(head, camera, shake, captivity.tilt, delta)
		return
	_state = PlayerCaptivity.State.FREE
	_view.settle()
	CaptiveView.rest(camera)


func _enter(body: CharacterBody3D, head: Node3D, captivity: PlayerCaptivity) -> void:
	_state = captivity.state
	_state_time = 0.0
	match _state:
		PlayerCaptivity.State.HELD:
			_view.settle()
		PlayerCaptivity.State.FLYING:
			body.velocity = captivity.throw_velocity
			_hit_something = false
			_view.start_fall(head, captivity.landing)
		PlayerCaptivity.State.DOWN:
			_view.start_landing(head)


func _be_held(
	body: CharacterBody3D, head: Node3D, captivity: PlayerCaptivity, delta: float
) -> void:
	var missing_path := captivity.eyes_point - head.global_position
	body.velocity = missing_path / delta
	body.move_and_slide()
	body.velocity = Vector3.ZERO
	_view.look_toward(body, head, captivity.look_point, delta)


func _fly(body: CharacterBody3D, head: Node3D, captivity: PlayerCaptivity, delta: float) -> void:
	body.velocity.y -= PlayerCaptivity.FALL_GRAVITY * delta
	var speed_before := body.velocity
	body.move_and_slide()
	if body.is_on_wall() and not _hit_something:
		_react_to_hit(body, head, captivity, speed_before)
	_view.turn_toward(body, captivity.look_point, delta)
	_view.tumble(head, delta)
	captivity.progress = minf(_state_time / LONGEST_FLIGHT, 1.0)
	var touched_ground := body.is_on_floor() and _state_time > SHORTEST_FLIGHT
	if touched_ground or _state_time > LONGEST_FLIGHT:
		captivity.hit_the_ground()


func _react_to_hit(
	body: CharacterBody3D, head: Node3D, captivity: PlayerCaptivity, speed_before: Vector3
) -> void:
	var push := body.velocity - speed_before
	if push.length() < HARD_HIT_SPEED:
		return
	_hit_something = true
	captivity.hit_an_obstacle()
	_view.start_fall(head, captivity.landing)


func _lie_down(
	body: CharacterBody3D, head: Node3D, captivity: PlayerCaptivity, delta: float
) -> void:
	_slide_to_a_stop(body, delta)
	captivity.progress = minf(_state_time / DOWN_SECONDS, 1.0)
	_view.collapse(head, captivity.progress)
	if _state_time >= DOWN_SECONDS:
		captivity.start_rising()


func _rise(body: CharacterBody3D, head: Node3D, captivity: PlayerCaptivity, delta: float) -> void:
	_slide_to_a_stop(body, delta)
	var rise_seconds: float = RISE_SECONDS[captivity.landing]
	captivity.progress = minf(_state_time / rise_seconds, 1.0)
	_view.get_up(head, captivity.progress, captivity.roll_share)
	if _state_time >= rise_seconds:
		captivity.release()


func _slide_to_a_stop(body: CharacterBody3D, delta: float) -> void:
	var ground_speed := Vector2(body.velocity.x, body.velocity.z)
	ground_speed = ground_speed.move_toward(Vector2.ZERO, PlayerCaptivity.GROUND_FRICTION * delta)
	var fall_speed := body.velocity.y - PlayerCaptivity.FALL_GRAVITY * delta
	body.velocity = Vector3(ground_speed.x, fall_speed, ground_speed.y)
	body.move_and_slide()
