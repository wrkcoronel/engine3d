class_name GunHandInertia
extends RefCounted

const TURN_STIFFNESS := 95.0
const TURN_DAMPING := 9.5
const LARGEST_TURN := 0.3
const MOVE_STIFFNESS := 90.0
const MOVE_DAMPING := 19.0
const MOVE_SHARE := 0.15
const LARGEST_MOVE := 0.03
const BODY_WEIGHT_SHIFT_SPEED := 9.0
const ARM_LENGTH := 0.4
const ROLL_SHARE := 0.55
const LONGEST_STEP := 1.0 / 120.0
const BREATH_TURN := Vector2(0.007, 0.01)
const BREATH_SPEED := Vector2(1.35, 0.8)

var position := Vector3.ZERO
var rotation := Vector3.ZERO

var _turn := Vector2.ZERO
var _turn_speed := Vector2.ZERO
var _move := Vector3.ZERO
var _move_speed := Vector3.ZERO
var _previous_view := Basis.IDENTITY
var _felt_velocity := Vector3.ZERO
var _has_previous := false
var _seconds := 0.0


func update(delta: float, view: Basis, body_velocity: Vector3, strength: float) -> void:
	_seconds += delta
	if _has_previous:
		_turn += turned_between(_previous_view, view)
	else:
		_felt_velocity = body_velocity
	_previous_view = view
	_has_previous = true
	_settle(delta, view.inverse(), body_velocity)
	_turn = _turn.limit_length(LARGEST_TURN)
	_move = _move.limit_length(LARGEST_MOVE)
	_write_pose(strength)


static func turned_between(before: Basis, after: Basis) -> Vector2:
	var old_forward := after.inverse() * -before.z
	var pitch := asin(clampf(old_forward.y, -1.0, 1.0))
	var yaw := atan2(-old_forward.x, -old_forward.z)
	return Vector2(pitch, yaw)


func _settle(delta: float, world_to_view: Basis, body_velocity: Vector3) -> void:
	var step_count := maxi(1, ceili(delta / LONGEST_STEP))
	var step := delta / float(step_count)
	for _step_index: int in step_count:
		_turn_speed += (-_turn * TURN_STIFFNESS - _turn_speed * TURN_DAMPING) * step
		_turn += _turn_speed * step
		var weight_shift := (body_velocity - _felt_velocity) * BODY_WEIGHT_SHIFT_SPEED
		_felt_velocity += weight_shift * step
		_move_speed -= world_to_view * weight_shift * MOVE_SHARE * step
		_move_speed += (-_move * MOVE_STIFFNESS - _move_speed * MOVE_DAMPING) * step
		_move += _move_speed * step


func _write_pose(strength: float) -> void:
	var breath := Vector2(
		sin(_seconds * BREATH_SPEED.x) * BREATH_TURN.x,
		sin(_seconds * BREATH_SPEED.y + 1.0) * BREATH_TURN.y
	)
	var turn := (_turn + breath) * strength
	rotation = Vector3(turn.x, turn.y, turn.y * ROLL_SHARE)
	var swing := Vector3(-sin(turn.y), sin(turn.x), 0.0) * ARM_LENGTH
	position = swing + _move * strength
