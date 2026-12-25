class_name OldCarLights
extends CarLights

signal switched(is_on: bool)

var _lamps := OldCarLamps.new()
var _is_on := false


func setup(car_body: Node3D, model: Node3D) -> void:
	_lamps.setup(car_body, model)


func turn(is_on: bool) -> void:
	_is_on = is_on
	_lamps.turn(is_on)
	switched.emit(is_on)


func update(braking: bool) -> void:
	_lamps.show_braking(braking)


func handle_key(key: InputEventKey) -> void:
	if not _driver_present:
		return
	if not key.pressed or key.echo:
		return
	if key.keycode != TOGGLE_KEY:
		return
	turn(not _is_on)
