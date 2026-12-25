class_name GunReloadPose
extends RefCounted

const NO_SHELL := -1.0

var offset := Vector3.ZERO
var raised := 0.0
var racking := 0.0
var turn := 0.0
var shell_progress := NO_SHELL
var lifts_tube_mouth := false
var shell_miss := 0.0
var slip_side := 1.0


func clear() -> void:
	offset = Vector3.ZERO
	raised = 0.0
	racking = 0.0
	turn = 0.0
	clear_shell()


func clear_shell() -> void:
	shell_progress = NO_SHELL
	shell_miss = 0.0
	lifts_tube_mouth = false


func has_shell() -> bool:
	return shell_progress >= 0.0
