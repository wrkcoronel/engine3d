class_name GunReloadPose
extends RefCounted

const NO_SHELL := -1.0

var offset := Vector3.ZERO
var raised := 0.0
var racking := 0.0
var turn := 0.0
var magazine_drop := Vector3.ZERO
var magazine_swapped := false
var shell_progress := NO_SHELL
var lifts_tube_mouth := false


func clear() -> void:
	offset = Vector3.ZERO
	raised = 0.0
	racking = 0.0
	turn = 0.0
	magazine_drop = Vector3.ZERO
	magazine_swapped = false
	clear_shell()


func clear_shell() -> void:
	shell_progress = NO_SHELL
	lifts_tube_mouth = false


func swap_magazine() -> void:
	magazine_swapped = true


func has_shell() -> bool:
	return shell_progress >= 0.0
