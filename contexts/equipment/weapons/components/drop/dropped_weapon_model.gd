class_name DroppedWeaponModel
extends RefCounted

const GLOW := preload("res://contexts/equipment/weapons/effects/dropped_weapon_glow.tres")
const WORLD_LAYER := 1
const SCOPE_IMAGE_NODE := "Imagem"
const SCOPE_LENSES_NODE := "Lentes"
const DARK_GLASS_COLOR := Color(0.02, 0.025, 0.04)
const DARK_GLASS_ROUGHNESS := 0.08


static func copy_of(model: Node3D) -> Node3D:
	var original := model.get_node(WeaponModelSetup.VISUAL_PATH) as Node3D
	var copy := original.duplicate(Node.DUPLICATE_USE_INSTANTIATION) as Node3D
	var model_size := Transform3D(Basis.from_scale(model.global_basis.get_scale()))
	copy.transform = model_size * original.transform
	_turn_off_the_scope(copy)
	_show_on_the_ground(copy)
	return copy


static func bounds_of(node: Node3D, placement: Transform3D) -> AABB:
	var bounds := AABB()
	var part := node as MeshInstance3D
	if part != null and part.mesh != null:
		bounds = placement * part.get_aabb()
	for child: Node in node.get_children():
		var child_part := child as Node3D
		if child_part == null or not child_part.visible:
			continue
		var child_bounds := bounds_of(child_part, placement * child_part.transform)
		bounds = _joined(bounds, child_bounds)
	return bounds


static func _joined(first: AABB, second: AABB) -> AABB:
	if not first.has_surface():
		return second
	if not second.has_surface():
		return first
	return first.merge(second)


static func _turn_off_the_scope(copy: Node3D) -> void:
	var image := copy.find_child(SCOPE_IMAGE_NODE, true, false)
	if image == null:
		return
	image.get_parent().remove_child(image)
	image.free()
	var lenses := copy.find_child(SCOPE_LENSES_NODE, true, false) as MeshInstance3D
	lenses.material_override = _dark_glass()


static func _dark_glass() -> StandardMaterial3D:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = DARK_GLASS_COLOR
	glass.roughness = DARK_GLASS_ROUGHNESS
	return glass


static func _show_on_the_ground(copy: Node3D) -> void:
	for node: Node in copy.find_children("*", "GeometryInstance3D", true, false):
		var part := node as GeometryInstance3D
		part.layers = WORLD_LAYER
		part.material_overlay = GLOW
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
