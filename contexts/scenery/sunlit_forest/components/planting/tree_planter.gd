class_name TreePlanter
extends Node3D

const TRUNK_HEIGHT := 5.0
const FIRE_SHADOW_LAYERS := 2
const FIRE_SHADOW_SIDES := 8
const FIRE_SHADOW_VIEW := 45.0

var _library: PlantLibrary
var _terrain: SunlitTerrain
var _random := RandomNumberGenerator.new()
var _trunks := StaticBody3D.new()
var _counts := {}
var _fire_shadow_mesh := _thin_column()


func setup(library: PlantLibrary, terrain: SunlitTerrain, random_seed: int) -> void:
	_library = library
	_terrain = terrain
	_random.seed = random_seed
	_trunks.name = "Trunks"
	add_child(_trunks)


func count_of(label: String) -> int:
	return _counts.get(label, 0) as int


func plant(kind: PlantKind, points: PackedVector2Array) -> void:
	_counts[kind.label] = points.size()
	for point: Vector2 in points:
		var placement := PlantPlacement.transform_for(kind, point, _terrain, _random)
		var variant := _random.randi_range(0, kind.near_meshes.size() - 1)
		_add_levels(kind, variant, placement)
		_add_trunk(kind, placement)


func _add_levels(kind: PlantKind, variant: int, placement: Transform3D) -> void:
	var near_mesh := kind.near_meshes[variant]
	var mid_mesh := kind.mid_meshes[variant]
	var far_mesh := kind.far_meshes[variant]
	var near_end := kind.near_distance
	var mid_end := kind.mid_distance
	var bounds := _library.mesh_named(near_mesh).get_aabb()
	var near_tree := _add_level(near_mesh, placement, 0.0, near_end, bounds)
	near_tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var near_shadow := _add_level(mid_mesh, placement, 0.0, near_end, bounds)
	near_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var mid_tree := _add_level(mid_mesh, placement, near_end, mid_end, bounds)
	mid_tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mid_shadow := _add_level(far_mesh, placement, near_end, mid_end, bounds)
	mid_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_add_level(far_mesh, placement, mid_end, kind.far_distance, bounds)


func _add_level(
	mesh_name: String,
	placement: Transform3D,
	view_begin: float,
	view_end: float,
	shared_bounds: AABB
) -> MeshInstance3D:
	var tree := _tree_node(mesh_name, placement)
	tree.visibility_range_begin = view_begin
	tree.visibility_range_end = view_end
	tree.custom_aabb = shared_bounds
	add_child(tree)
	return tree


func _tree_node(mesh_name: String, placement: Transform3D) -> MeshInstance3D:
	var tree := MeshInstance3D.new()
	tree.mesh = _library.mesh_named(mesh_name)
	tree.transform = placement
	return tree


func _add_trunk(kind: PlantKind, placement: Transform3D) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = kind.trunk_radius * placement.basis.get_scale().x
	shape.height = TRUNK_HEIGHT
	var collision := CollisionShape3D.new()
	collision.shape = shape
	var upright := placement.orthonormalized()
	collision.transform = upright.translated_local(Vector3.UP * TRUNK_HEIGHT * 0.5)
	_trunks.add_child(collision)
	_add_fire_shadow(shape.radius, collision.transform)


func _add_fire_shadow(radius: float, placement: Transform3D) -> void:
	var shadow := MeshInstance3D.new()
	shadow.mesh = _fire_shadow_mesh
	shadow.transform = placement.scaled_local(Vector3(radius, 1.0, radius))
	shadow.layers = FIRE_SHADOW_LAYERS
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shadow.visibility_range_end = FIRE_SHADOW_VIEW
	add_child(shadow)


static func _thin_column() -> CylinderMesh:
	var column := CylinderMesh.new()
	column.top_radius = 0.4
	column.bottom_radius = 0.55
	column.height = TRUNK_HEIGHT
	column.radial_segments = FIRE_SHADOW_SIDES
	column.rings = 0
	return column
