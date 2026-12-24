class_name GunCaptiveDrop
extends RefCounted

const LOWERED := Vector3(0.05, -0.5, 0.12)
const LOWERED_TURN := Vector3(-0.7, 0.0, 0.0)
const LOWER_SPEED := 4.0
const RAISE_SPEED := 2.5

var amount := 0.0


func update(delta: float, is_captive: bool) -> void:
	if is_captive:
		amount = move_toward(amount, 1.0, delta * LOWER_SPEED)
		return
	amount = move_toward(amount, 0.0, delta * RAISE_SPEED)


func hides_model() -> bool:
	return amount >= 1.0


func position() -> Vector3:
	return LOWERED * smoothstep(0.0, 1.0, amount)


func rotation() -> Vector3:
	return LOWERED_TURN * smoothstep(0.0, 1.0, amount)
