class_name HouseCollider
extends RefCounted

var center: Vector3
var size: Vector3
var turn: Vector3


func _init(box_center: Vector3, box_size: Vector3, box_turn: Vector3 = Vector3.ZERO) -> void:
	center = box_center
	size = box_size
	turn = box_turn


func placement() -> Transform3D:
	return Transform3D(Basis.from_euler(turn), center)


func bounds() -> AABB:
	var half_size := size * 0.5
	var local_box := AABB(-half_size, size)
	return placement() * local_box
