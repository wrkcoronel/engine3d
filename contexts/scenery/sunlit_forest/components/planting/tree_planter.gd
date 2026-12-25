class_name TreePlanter
extends Node3D

const TRUNK_HEIGHT := 5.0
const FIRE_SHADOW_SIDES := 8

var _library: PlantLibrary
var _terrain: SunlitTerrain
var _random := RandomNumberGenerator.new()
var _trunks := StaticBody3D.new()
var _streamer := PlantStreamer.new()
var _counts := {}
var _fire_shadow_mesh := _thin_column()


func setup(library: PlantLibrary, terrain: SunlitTerrain, random_seed: int) -> void:
	_library = library
	_terrain = terrain
	_random.seed = random_seed
	_trunks.name = "Trunks"
	add_child(_trunks)
	_streamer.name = "TreeStreamer"
	add_child(_streamer)


func count_of(label: String) -> int:
	return _counts.get(label, 0) as int


func streamer() -> PlantStreamer:
	return _streamer


func plant(kind: PlantKind, points: PackedVector2Array) -> void:
	_counts[kind.label] = points.size()
	var trees: Array[PlantGroup] = []
	for point: Vector2 in points:
		var placement := PlantPlacement.transform_for(kind, point, _terrain, _random)
		var variant := _random.randi_range(0, kind.near_meshes.size() - 1)
		var trunk_radius := kind.trunk_radius * placement.basis.get_scale().x
		var trunk_placement := _trunk_placement(placement)
		_add_trunk(trunk_radius, trunk_placement)
		var tree := _tree_of(kind, variant, placement)
		tree.fire_shadow_mesh = _fire_shadow_mesh
		tree.fire_shadow_placement = trunk_placement.scaled_local(
			Vector3(trunk_radius, 1.0, trunk_radius)
		)
		trees.append(tree)
	_streamer.add_groups(trees)


func _tree_of(kind: PlantKind, variant: int, placement: Transform3D) -> PlantedTree:
	var tree := PlantedTree.new()
	tree.near_mesh = _library.mesh_named(kind.near_meshes[variant])
	tree.mid_mesh = _library.mesh_named(kind.mid_meshes[variant])
	tree.far_mesh = _library.mesh_named(kind.far_meshes[variant])
	tree.near_end = kind.near_distance
	tree.mid_end = kind.mid_distance
	tree.view_end = kind.far_distance
	tree.plant_at(placement)
	return tree


func _trunk_placement(placement: Transform3D) -> Transform3D:
	var upright := placement.orthonormalized()
	return upright.translated_local(Vector3.UP * TRUNK_HEIGHT * 0.5)


func _add_trunk(radius: float, placement: Transform3D) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = TRUNK_HEIGHT
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.transform = placement
	_trunks.add_child(collision)


static func _thin_column() -> CylinderMesh:
	var column := CylinderMesh.new()
	column.top_radius = 0.4
	column.bottom_radius = 0.55
	column.height = TRUNK_HEIGHT
	column.radial_segments = FIRE_SHADOW_SIDES
	column.rings = 0
	return column
