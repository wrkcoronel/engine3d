class_name OldCarGearLever
extends RefCounted

const LEVER_NAME := "AlavancaCambio"
const KNOB_IN_LEVER := Vector3(0.0, 0.36, 0.032)
const SLOT_OF_GEAR: Dictionary[int, Vector2] = {
	CarEngine.FIRST: Vector2(-1.0, 1.0),
	2: Vector2(-1.0, -1.0),
	3: Vector2(0.0, 1.0),
	4: Vector2(0.0, -1.0),
	CarEngine.REVERSE: Vector2(1.0, -1.0),
}
const SIDEWAYS_ANGLE := deg_to_rad(11.0)
const FORWARD_ANGLE := deg_to_rad(11.0)
const SLOTS_PER_SECOND := 11.0
const HAND_STAYS_SECONDS := 0.14

var slot := SLOT_OF_GEAR[CarEngine.FIRST]

var _lever: Node3D
var _rest_basis := Basis.IDENTITY
var _seconds_since_moving := HAND_STAYS_SECONDS


static func slot_after(from: Vector2, target: Vector2, step: float) -> Vector2:
	var is_in_target_column := is_equal_approx(from.x, target.x)
	if is_in_target_column:
		return Vector2(target.x, move_toward(from.y, target.y, step))
	var is_in_neutral := is_zero_approx(from.y)
	if is_in_neutral:
		return Vector2(move_toward(from.x, target.x, step), 0.0)
	return Vector2(from.x, move_toward(from.y, 0.0, step))


func setup(model: Node3D) -> void:
	_lever = model.get_node(LEVER_NAME) as Node3D
	_lever.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rest_basis = _lever.basis
	_lean()


func update(gear: int, is_hand_ready: bool, delta: float) -> void:
	var target := SLOT_OF_GEAR[gear]
	if slot.is_equal_approx(target):
		_seconds_since_moving += delta
		return
	_seconds_since_moving = 0.0
	if not is_hand_ready:
		return
	slot = slot_after(slot, target, SLOTS_PER_SECOND * delta)
	_lean()


func wants_hand() -> bool:
	return _seconds_since_moving < HAND_STAYS_SECONDS


func knob_position() -> Vector3:
	return _lever.transform * KNOB_IN_LEVER


func _lean() -> void:
	var forward := Basis(Vector3.RIGHT, -slot.y * FORWARD_ANGLE)
	var sideways := Basis(Vector3.BACK, -slot.x * SIDEWAYS_ANGLE)
	_lever.basis = sideways * forward * _rest_basis
