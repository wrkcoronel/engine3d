class_name StreamMoment
extends RefCounted

const MOVING_SPEED := 0.5

var floor_name := ""
var place_name := ""
var is_outside := true
var walking_speed := 0.0
var is_running := false
var is_on_floor := true
var light_on := false
var battery_charge := 100.0
var battery_low := false


func is_moving() -> bool:
	return walking_speed > MOVING_SPEED
