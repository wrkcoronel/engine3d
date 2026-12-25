class_name HandGrip
extends Marker3D

@export var finger_bends := PackedVector3Array()
@export var finger_spread := 0.0
@export var thumb_across := 0.0
@export var elbow_in_view := Vector3(0.0, -1.0, 0.0)
@export_range(0.0, 1.0) var follow_turn := 1.0
@export var turn_pivot := Vector3.ZERO

var _rest_in_model := Transform3D.IDENTITY


func remember_rest(model: Node3D) -> void:
	_rest_in_model = model.global_transform.affine_inverse() * global_transform


func held(model: Node3D) -> HeldHand:
	return held_at(_place(model))


func held_at(palm: Transform3D) -> HeldHand:
	var hand := HeldHand.new()
	hand.palm = palm.orthonormalized()
	hand.finger_bends = finger_bends
	hand.finger_spread = finger_spread
	hand.thumb_across = thumb_across
	hand.elbow_in_view = elbow_in_view
	hand.weight = 1.0
	return hand


func _place(model: Node3D) -> Transform3D:
	var model_place := model.get_global_transform_interpolated()
	var in_model := model.global_transform.affine_inverse() * global_transform
	var full := model_place * in_model
	if follow_turn >= 1.0:
		return full
	var still := model_place * _rest_in_model
	var still_turn := still.basis.get_rotation_quaternion()
	var turn := still_turn.slerp(full.basis.get_rotation_quaternion(), follow_turn)
	var part := get_parent() as Node3D
	var pivot := part.get_global_transform_interpolated() * turn_pivot
	var from_pivot := transform.affine_inverse() * turn_pivot
	return Transform3D(Basis(turn), pivot - Basis(turn) * from_pivot)
