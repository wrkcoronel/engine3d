class_name OldCarDoor
extends RefCounted

const DOOR_NAME := "PortaMotorista"
const WINDOW_NAME := "VidroPorta"
const OPEN_ANGLE := deg_to_rad(62.0)
const CLOSING_SECONDS := 0.7
const PULL_FROM_HINGE := Vector3(0.06, 0.11, 0.5)

var share_open := 0.0

var _door: Node3D
var _window: Node3D
var _closing: Tween


func setup(model: Node3D) -> void:
	_door = model.get_node(DOOR_NAME) as Node3D
	_window = model.get_node(WINDOW_NAME) as Node3D


func open_to(share: float) -> void:
	if _closing != null:
		_closing.kill()
	_swing_to(share)


func close() -> void:
	if is_zero_approx(share_open):
		return
	_closing = _door.create_tween()
	_closing.set_trans(Tween.TRANS_QUAD)
	_closing.set_ease(Tween.EASE_IN)
	_closing.tween_method(_swing_to, share_open, 0.0, CLOSING_SECONDS * share_open)


func pull_place() -> Transform3D:
	return Transform3D(_door.basis, _door.transform * PULL_FROM_HINGE)


func _swing_to(share: float) -> void:
	share_open = clampf(share, 0.0, 1.0)
	var angle := -OPEN_ANGLE * share_open
	_door.rotation.y = angle
	_window.rotation.y = angle
