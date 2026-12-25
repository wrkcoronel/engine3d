class_name OldCarHood
extends RefCounted

const HOOD_NAME := "Capo"
const OPEN_ANGLE_DEGREES := 50.0
const OPENING_SECONDS := 1.4
const CLOSING_SECONDS := 0.35

var _hood: Node3D
var _is_open := false
var _swing: Tween


func setup(model: Node3D) -> void:
	_hood = model.get_node(HOOD_NAME) as Node3D


func open() -> void:
	if _is_open:
		return
	_is_open = true
	_swing_to(OPEN_ANGLE_DEGREES, OPENING_SECONDS)


func close() -> void:
	if not _is_open:
		return
	_is_open = false
	_swing_to(0.0, CLOSING_SECONDS)


func _swing_to(angle_degrees: float, seconds: float) -> void:
	if _swing != null:
		_swing.kill()
	_swing = _hood.create_tween()
	_swing.set_trans(Tween.TRANS_CUBIC)
	_swing.set_ease(Tween.EASE_IN_OUT)
	_swing.tween_property(_hood, "rotation_degrees:x", angle_degrees, seconds)
