class_name OldCarHandbrake
extends RefCounted

const LEVER_NAME := "FreioDeMao"
const GRIP_IN_LEVER := Vector3(0.0, 0.031, -0.24)
const PULLED_ANGLE := deg_to_rad(27.0)
const PULL_SECONDS := 0.22

var pulled_share := 1.0

var _lever: Node3D
var _rest_basis := Basis.IDENTITY
var _is_wanted := true


func setup(model: Node3D) -> void:
	_lever = model.get_node(LEVER_NAME) as Node3D
	_lever.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rest_basis = _lever.basis
	_lift()


func update(is_pulled: bool, is_hand_ready: bool, delta: float) -> void:
	_is_wanted = is_pulled
	if not is_hand_ready:
		return
	pulled_share = move_toward(pulled_share, _wanted_share(), delta / PULL_SECONDS)
	_lift()


func wants_hand() -> bool:
	return _is_wanted or pulled_share > 0.0


func grip_place() -> Transform3D:
	return _lever.transform * Transform3D(Basis.IDENTITY, GRIP_IN_LEVER)


func _wanted_share() -> float:
	if _is_wanted:
		return 1.0
	return 0.0


func _lift() -> void:
	var lifted := Basis(Vector3.RIGHT, PULLED_ANGLE * smoothstep(0.0, 1.0, pulled_share))
	_lever.basis = lifted * _rest_basis
