class_name OldCarExit
extends Node

signal door_opened
signal finished

var is_playing := false

var _camera: OldCarCamera
var _cabin: OldCarCabin
var _door: OldCarDoor
var _path: OldCarExitPath
var _elapsed := 0.0
var _has_opened_door := false


func setup(camera: OldCarCamera, cabin: OldCarCabin, door: OldCarDoor) -> void:
	_camera = camera
	_cabin = cabin
	_door = door
	set_process(false)


func play(standing_eyes: Transform3D, watches_engine: bool) -> void:
	_path = OldCarExitPath.new(_camera.transform, standing_eyes, watches_engine)
	_elapsed = 0.0
	_has_opened_door = false
	is_playing = true
	_camera.is_led_by_exit = true
	set_process(true)


func stop() -> void:
	if not is_playing:
		return
	is_playing = false
	_camera.is_led_by_exit = false
	_camera.return_to_seat()
	_door.close()
	set_process(false)


func _process(delta: float) -> void:
	_elapsed += delta
	_camera.transform = _path.head_at(_elapsed)
	_door.open_to(_path.door_share_at(_elapsed))
	_cabin.lead_exit_hands(_elapsed, _door.pull_place(), delta)
	if not _has_opened_door and _door.share_open > 0.0:
		_has_opened_door = true
		door_opened.emit()
	if _elapsed >= _path.seconds():
		set_process(false)
		finished.emit()
