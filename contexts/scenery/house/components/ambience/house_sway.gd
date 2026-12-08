class_name HouseSway
extends Node3D

var swing_degrees := 1.5
var swing_speed := 0.7
var phase := 0.0
var _seconds := 0.0


func _process(delta: float) -> void:
	_seconds += delta
	rotation.x = deg_to_rad(swing_degrees) * sin(_seconds * swing_speed + phase)
