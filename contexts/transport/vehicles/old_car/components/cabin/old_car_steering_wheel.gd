class_name OldCarSteeringWheel
extends RefCounted

const WHEEL_NAME := "Volante"
const TURNS_PER_WHEEL_ANGLE := 6.0
const RESPONSE := 20.0
const RIM_RADIUS := 0.19

var turn := 0.0

var _wheel: Node3D
var _rest_basis := Basis.IDENTITY


func setup(model: Node3D) -> void:
	_wheel = model.get_node(WHEEL_NAME) as Node3D
	_wheel.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rest_basis = _wheel.basis


func update(steer_angle: float, delta: float) -> void:
	var wanted_turn := steer_angle * TURNS_PER_WHEEL_ANGLE
	turn = lerpf(turn, wanted_turn, 1.0 - exp(-RESPONSE * delta))
	_wheel.basis = _rest_basis * Basis(Vector3.UP, turn)


func toward_driver() -> Vector3:
	return _rest_basis.y.normalized()


func rim_point(angle_from_top: float) -> Vector3:
	return _wheel.position + rim_direction(angle_from_top) * RIM_RADIUS


func rim_direction(angle_from_top: float) -> Vector3:
	var axis := toward_driver()
	var top := (Vector3.UP - axis * axis.y).normalized()
	return top * cos(angle_from_top) + Vector3.RIGHT * sin(angle_from_top)
