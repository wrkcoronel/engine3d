class_name OldCarCamera
extends CarCamera

const LARGEST_HEAD_YAW := deg_to_rad(115.0)
const LOWEST_HEAD_PITCH := deg_to_rad(-65.0)
const HIGHEST_HEAD_PITCH := deg_to_rad(35.0)
const HEAD_TURN_SPEED := 2.2

@export var resting_pitch_degrees := -7.0

var is_led_by_exit := false
var _seat_place := Vector3.ZERO


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_shake_noise.frequency = 1.0
	_seat_place = position


func snap() -> void:
	_look_yaw = 0.0
	_pitch = deg_to_rad(resting_pitch_degrees)
	_turn_head()


func return_to_seat() -> void:
	position = _seat_place
	snap()


func follow(delta: float) -> void:
	if is_led_by_exit:
		return
	_turn_head()
	_apply_shake(delta)


func turn_head_toward(yaw: float, pitch_offset: float, delta: float) -> void:
	if is_led_by_exit:
		return
	var share := 1.0 - exp(-HEAD_TURN_SPEED * delta)
	var wanted_pitch := deg_to_rad(resting_pitch_degrees) + pitch_offset
	_look_yaw = lerpf(_look_yaw, yaw, share)
	_pitch = lerpf(_pitch, wanted_pitch, share)


func add_look(relative: Vector2) -> void:
	if is_led_by_exit:
		return
	var wanted_yaw := _look_yaw - relative.x * cam_mouse_sens
	var wanted_pitch := _pitch - relative.y * cam_mouse_sens
	_look_yaw = clampf(wanted_yaw, -LARGEST_HEAD_YAW, LARGEST_HEAD_YAW)
	_pitch = clampf(wanted_pitch, LOWEST_HEAD_PITCH, HIGHEST_HEAD_PITCH)
	_turn_head()


func _turn_head() -> void:
	rotation = Vector3(_pitch, _look_yaw, 0.0)
