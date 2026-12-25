class_name OldCarShadow

const HULL_NAME := "SombraCarro"
const WHEEL_PREFIX := "Wheel"


static func simplify(model: Node3D) -> void:
	for child: Node in model.get_children():
		var part := child as GeometryInstance3D
		if part != null:
			part.cast_shadow = _setting_for(String(part.name))


static func _setting_for(part_name: String) -> GeometryInstance3D.ShadowCastingSetting:
	if part_name == HULL_NAME:
		return GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if part_name.begins_with(WHEEL_PREFIX):
		return GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
