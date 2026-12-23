class_name ChestMount
extends RefCounted

const CHEST_OFFSET := Vector3(-0.13, -0.3, -0.16)
const FOLLOW_SPEED := 9.0
const PITCH_SHARE := 0.85
const STEP_FREQUENCY := 8.5
const STEP_TWIST := Vector3(0.018, 0.022, 0.0)
const STEP_LIFT := 0.012
const FULL_WALK_SPEED := 6.0

var _yaw := 0.0
var _pitch := 0.0
var _phase := 0.0
var _walk_amount := 0.0
var _is_placed := false


func update(delta: float, view: Transform3D, ground_speed: float) -> Transform3D:
	var angles := view.basis.get_euler()
	if not _is_placed:
		_yaw = angles.y
		_pitch = angles.x * PITCH_SHARE
		_is_placed = true
	var follow := 1.0 - exp(-FOLLOW_SPEED * delta)
	_yaw = lerp_angle(_yaw, angles.y, follow)
	_pitch = lerpf(_pitch, angles.x * PITCH_SHARE, follow)
	var walk_target := clampf(ground_speed / FULL_WALK_SPEED, 0.0, 1.0)
	_walk_amount = lerpf(_walk_amount, walk_target, follow)
	_phase += delta * STEP_FREQUENCY * minf(_walk_amount * 2.0, 1.0)
	return _pose(view.origin, angles.y)


func _pose(eye: Vector3, body_yaw: float) -> Transform3D:
	var lift := absf(sin(_phase)) * _walk_amount
	var twist := Vector3(lift * STEP_TWIST.x, cos(_phase) * _walk_amount * STEP_TWIST.y, 0.0)
	var direction := Basis.from_euler(Vector3(_pitch + twist.x, _yaw + twist.y, 0.0))
	var chest := Basis(Vector3.UP, body_yaw) * CHEST_OFFSET
	return Transform3D(direction, eye + chest + Vector3.UP * lift * STEP_LIFT)
