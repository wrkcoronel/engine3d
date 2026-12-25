class_name PlantedTree
extends PlantGroup

const FIRE_SHADOW_LAYERS := 2
const FIRE_SHADOW_VIEW := 45.0

var near_mesh: Mesh
var mid_mesh: Mesh
var far_mesh: Mesh
var fire_shadow_mesh: Mesh
var placement := Transform3D.IDENTITY
var fire_shadow_placement := Transform3D.IDENTITY
var near_end := 0.0
var mid_end := 0.0


func plant_at(place: Transform3D) -> void:
	placement = place
	origin = place.origin
	bounds = Transform3D(place.basis) * near_mesh.get_aabb()


func show_in(parent: Node3D) -> void:
	_node = Node3D.new()
	_add_level(near_mesh, 0.0, near_end, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_level(mid_mesh, 0.0, near_end, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	_add_level(mid_mesh, near_end, mid_end, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_level(far_mesh, near_end, mid_end, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	_add_level(far_mesh, mid_end, view_end, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	_add_fire_shadow()
	parent.add_child(_node)


func _add_level(
	level_mesh: Mesh,
	level_begin: float,
	level_end: float,
	shadow_casting: GeometryInstance3D.ShadowCastingSetting
) -> void:
	var level := MeshInstance3D.new()
	level.mesh = level_mesh
	level.transform = placement
	level.custom_aabb = near_mesh.get_aabb()
	level.visibility_range_begin = level_begin
	level.visibility_range_end = level_end
	level.cast_shadow = shadow_casting
	_node.add_child(level)


func _add_fire_shadow() -> void:
	var shadow := MeshInstance3D.new()
	shadow.mesh = fire_shadow_mesh
	shadow.transform = fire_shadow_placement
	shadow.layers = FIRE_SHADOW_LAYERS
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shadow.visibility_range_end = FIRE_SHADOW_VIEW
	_node.add_child(shadow)
