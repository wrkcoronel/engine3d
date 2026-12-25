class_name OldCarPedals
extends RefCounted

const CLUTCH_NAME := "PedalEmbreagem"
const BRAKE_NAME := "PedalFreio"
const ACCELERATOR_NAME := "PedalAcelerador"
const PRESSED_ANGLE := deg_to_rad(17.0)
const PRESSES_PER_SECOND := 7.0

var _pedals: Dictionary[String, Node3D] = {}
var _pressed: Dictionary[String, float] = {}


func setup(model: Node3D) -> void:
	for pedal_name: String in [CLUTCH_NAME, BRAKE_NAME, ACCELERATOR_NAME]:
		var pedal := model.get_node(pedal_name) as Node3D
		pedal.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_pedals[pedal_name] = pedal
		_pressed[pedal_name] = 0.0


func update(controls: OldCarControls, is_shifting: bool, delta: float) -> void:
	var clutch := 0.0
	if is_shifting:
		clutch = 1.0
	var brake := 0.0
	var accelerator := absf(controls.throttle)
	if controls.is_braking:
		brake = 1.0
		accelerator = 0.0
	_press(CLUTCH_NAME, clutch, delta)
	_press(BRAKE_NAME, brake, delta)
	_press(ACCELERATOR_NAME, accelerator, delta)


func _press(pedal_name: String, amount: float, delta: float) -> void:
	var step := PRESSES_PER_SECOND * delta
	_pressed[pedal_name] = move_toward(_pressed[pedal_name], amount, step)
	_pedals[pedal_name].basis = Basis(Vector3.RIGHT, PRESSED_ANGLE * _pressed[pedal_name])
