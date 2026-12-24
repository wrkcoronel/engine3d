class_name MagazineWellView
extends RefCounted

const MARKER := "Recarga"


static func raise(pose: GunModelPose, model: Node3D, amount: float) -> void:
	if amount <= 0.0:
		return
	var well := model.get_node_or_null(MARKER) as Marker3D
	if well != null:
		_turn_to_marker(pose, model, well, amount)


static func show_rack(pose: GunModelPose, model: Node3D, amount: float) -> void:
	if amount <= 0.0:
		return
	_turn_to_marker(pose, model, AmmoCheckPose.marker(model, true), amount)


static func _turn_to_marker(
	pose: GunModelPose, model: Node3D, marker: Marker3D, amount: float
) -> void:
	var seen_position := AmmoCheckPose.gun_position(marker, model.scale)
	var seen_basis := AmmoCheckPose.gun_basis(marker)
	pose.turn_to(seen_position, seen_basis, amount)
