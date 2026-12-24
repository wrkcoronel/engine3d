class_name CaptiveView
extends RefCounted

const LOOK_EASING := 9.0
const FASTEST_LOOK_TURN := 7.5
const FLIGHT_SHARE_OF_LYING := 0.6
const FLIGHT_SECONDS_TO_TUMBLE := 0.8
const COLLAPSE_SHARE := 0.3
const EFFORT_SHARE := 0.5
const EFFORT_DROP := 1.0
const EFFORT_PITCH := -0.85
const EFFORT_SHAKE := 0.45
const PUSH_FADE_SHARE := 0.8
const HALF_WAY_ROLL := 1.35
const SHAKE_ROLL := 0.035
const SHAKE_DISTANCE := 0.012
const SHAKE_FADE_SPEED := 6.0
const TILT_FADE_SPEED := 2.5

var _drop := 0.0
var _roll := 0.0
var _roll_side := 1.0
var _departure := CaptivePose.new()
var _lying := CaptivePose.new()
var _time_tumbling := 0.0
var _shake := 0.0
var _shake_time := 0.0
var _tilt := 0.0


func settle() -> void:
	_drop = 0.0
	_roll = 0.0
	_shake = 0.0
	_tilt = 0.0


func start_fall(head: Node3D, landing: PlayerCaptivity.Landing) -> void:
	_lying = CaptivePose.lying(landing)
	_time_tumbling = 0.0
	_remember_departure(head)
	_roll_side = signf(_lying.roll)
	if is_zero_approx(_roll_side):
		_roll_side = 1.0


func start_landing(head: Node3D) -> void:
	_remember_departure(head)


func look_toward(body: Node3D, head: Node3D, point: Vector3, delta: float) -> void:
	var offset := point - head.global_position
	var flat_distance := Vector2(offset.x, offset.z).length()
	if flat_distance < 0.01:
		return
	turn_toward(body, point, delta)
	var wanted_pitch := atan2(offset.y, flat_distance)
	head.rotation.x += look_turn(head.rotation.x, wanted_pitch, delta)


func turn_toward(body: Node3D, point: Vector3, delta: float) -> void:
	var offset := point - body.global_position
	var wanted_yaw := atan2(-offset.x, -offset.z)
	body.rotation.y += look_turn(body.rotation.y, wanted_yaw, delta)


static func look_turn(from: float, to: float, delta: float) -> float:
	var eased_turn := angle_difference(from, to) * (1.0 - exp(-LOOK_EASING * delta))
	var widest_turn := FASTEST_LOOK_TURN * delta
	return clampf(eased_turn, -widest_turn, widest_turn)


func tumble(head: Node3D, delta: float) -> void:
	_time_tumbling += delta
	var tumbled := smoothstep(0.0, FLIGHT_SECONDS_TO_TUMBLE, _time_tumbling)
	var tumbling := CaptivePose.new()
	tumbling.drop = _lying.drop * FLIGHT_SHARE_OF_LYING
	tumbling.pitch = _lying.pitch * FLIGHT_SHARE_OF_LYING
	tumbling.roll = _lying.roll * FLIGHT_SHARE_OF_LYING
	_take(head, _departure.blended_with(tumbling, tumbled))


func collapse(head: Node3D, progress: float) -> void:
	var collapsed := smoothstep(0.0, COLLAPSE_SHARE, progress)
	_take(head, _departure.blended_with(_lying, collapsed))


func get_up(head: Node3D, progress: float, roll_share: float) -> void:
	if progress < roll_share:
		_turn_over(head, progress / roll_share)
		return
	var start := CaptivePose.prone()
	if is_zero_approx(roll_share):
		start = _lying
	var effort_end := lerpf(roll_share, 1.0, EFFORT_SHARE)
	var moments: Array[float] = [roll_share, effort_end, 1.0]
	var pose := CaptivePose.new()
	pose.drop = KeyedTrack.value_at(moments, [start.drop, EFFORT_DROP, 0.0], progress)
	pose.pitch = KeyedTrack.value_at(moments, [start.pitch, EFFORT_PITCH, 0.0], progress)
	pose.roll = KeyedTrack.value_at(moments, [start.roll, 0.0, 0.0], progress)
	_take(head, pose)


static func effort(progress: float, roll_share: float) -> float:
	var push := clampf(inverse_lerp(roll_share, 1.0, progress), 0.0, 1.0)
	var moments: Array[float] = [0.0, EFFORT_SHARE * 0.4, EFFORT_SHARE, PUSH_FADE_SHARE]
	return KeyedTrack.value_at(moments, [0.0, EFFORT_SHAKE, EFFORT_SHAKE, 0.0], push)


func _turn_over(head: Node3D, share: float) -> void:
	var turned := smoothstep(0.0, 1.0, share)
	var pose := _lying.blended_with(CaptivePose.prone(), turned)
	var missing_roll := HALF_WAY_ROLL - absf(_lying.roll)
	pose.roll += _roll_side * maxf(missing_roll, 0.0) * sin(turned * PI)
	_take(head, pose)


func _remember_departure(head: Node3D) -> void:
	_departure = CaptivePose.new()
	_departure.drop = _drop
	_departure.pitch = head.rotation.x
	_departure.roll = _roll


func _take(head: Node3D, pose: CaptivePose) -> void:
	_drop = pose.drop
	_roll = pose.roll
	head.rotation.x = pose.pitch


func apply(
	head: Node3D, camera: Camera3D, wanted_shake: float, wanted_tilt: float, delta: float
) -> void:
	_shake_time += delta
	_shake = move_toward(_shake, wanted_shake, SHAKE_FADE_SPEED * delta)
	_tilt = move_toward(_tilt, wanted_tilt, TILT_FADE_SPEED * delta)
	var tremble := Vector3(sin(_shake_time * 31.0), sin(_shake_time * 43.0), 0.0)
	var drop := head.basis.inverse() * (Vector3.DOWN * _drop)
	camera.position = drop + tremble * SHAKE_DISTANCE * _shake
	var tremble_roll := sin(_shake_time * 23.0) * SHAKE_ROLL * _shake
	camera.rotation.z = _roll + tremble_roll + _tilt


static func rest(camera: Camera3D) -> void:
	camera.position = Vector3.ZERO
	camera.rotation = Vector3.ZERO
