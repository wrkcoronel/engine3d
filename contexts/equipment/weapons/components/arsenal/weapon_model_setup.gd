class_name WeaponModelSetup
extends RefCounted

const VISUAL_PATH := "Visual"


static func prepare(model: Node3D, action: GunAction, casts_shadow: bool) -> void:
	model.visible = false
	MagazineRoundsView.prepare(model)
	action.prepare(model)
	if casts_shadow:
		_turn_on_part_shadows(model)


static func _turn_on_part_shadows(model: Node3D) -> void:
	var visual := model.get_node(VISUAL_PATH)
	for part: Node in visual.find_children("*", "MeshInstance3D", true, false):
		var mesh_part := part as MeshInstance3D
		mesh_part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
