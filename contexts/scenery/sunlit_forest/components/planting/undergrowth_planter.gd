class_name UndergrowthPlanter
extends Node3D

const CELL_SIZE := 7.0
const COVER_GROUP := "plant_cover"

var _library: PlantLibrary
var _terrain: SunlitTerrain
var _random := RandomNumberGenerator.new()
var _counts := {}
var _cover := PlantCover.new()
var _solid_props := SolidProps.new()
var _streamer := PlantStreamer.new()


func setup(library: PlantLibrary, terrain: SunlitTerrain, random_seed: int) -> void:
	_library = library
	_terrain = terrain
	_random.seed = random_seed
	add_to_group(COVER_GROUP)
	_solid_props.name = "SolidProps"
	add_child(_solid_props)
	_streamer.name = "Streamer"
	add_child(_streamer)


func count_of(label: String) -> int:
	return _counts.get(label, 0) as int


func hides(place: Vector3) -> bool:
	var local_place := to_local(place)
	return _cover.hides(Vector2(local_place.x, local_place.z))


func streamer() -> PlantStreamer:
	return _streamer


func plant(kind: PlantKind, points: PackedVector2Array) -> void:
	_counts[kind.label] = points.size()
	if kind.hides_things:
		_cover.add_points(points)
	var cells := ForestScatter.group_by_cell(points, CELL_SIZE)
	for cell_value: Variant in cells:
		var cell := cell_value as Vector2i
		var cell_points := cells[cell] as PackedVector2Array
		var cell_center := (Vector2(cell) + Vector2.ONE * 0.5) * CELL_SIZE
		_plant_cell(kind, cell_points, cell_center)


func _plant_cell(kind: PlantKind, points: PackedVector2Array, cell_center: Vector2) -> void:
	var center_height := _terrain.height_at(cell_center)
	var origin := Vector3(cell_center.x, center_height, cell_center.y)
	var placements: Array[Transform3D] = []
	for point: Vector2 in points:
		var placement := PlantPlacement.transform_for(kind, point, _terrain, _random)
		placement.origin -= origin
		placements.append(placement)
	var groups := _near_groups(kind, placements, origin)
	groups.append_array(_mid_groups(kind, placements, origin))
	_share_bounds(groups)
	_streamer.add_groups(groups)


func _near_groups(
	kind: PlantKind, placements: Array[Transform3D], origin: Vector3
) -> Array[PlantGroup]:
	var groups := _groups_for(kind.near_meshes, placements, origin)
	for group: PlantGroup in groups:
		group.view_end = kind.near_distance
		group.casts_shadow = kind.casts_shadow
		if kind.is_solid:
			group.layers = 1 | PlantedTree.FIRE_SHADOW_LAYERS
	if kind.is_solid:
		_add_collisions(kind.near_meshes, placements, origin)
	return groups


func _mid_groups(
	kind: PlantKind, placements: Array[Transform3D], origin: Vector3
) -> Array[PlantGroup]:
	var groups := _groups_for(kind.mid_meshes, placements, origin)
	for group: PlantGroup in groups:
		group.view_begin = kind.near_distance
		group.view_end = kind.far_distance
		group.casts_shadow = kind.mid_casts_shadow
	return groups


func _groups_for(
	mesh_names: Array[String], placements: Array[Transform3D], origin: Vector3
) -> Array[PlantGroup]:
	var groups: Array[PlantGroup] = []
	for variant: int in mini(mesh_names.size(), placements.size()):
		var group := PlantGroup.new()
		group.mesh = _library.mesh_named(mesh_names[variant])
		group.origin = origin
		for index: int in range(variant, placements.size(), mesh_names.size()):
			group.placements.append(placements[index])
		groups.append(group)
	return groups


func _share_bounds(groups: Array[PlantGroup]) -> void:
	var bounds := groups[0].measure()
	for group: PlantGroup in groups:
		bounds = bounds.merge(group.measure())
	for group: PlantGroup in groups:
		group.bounds = bounds


func _add_collisions(
	mesh_names: Array[String], placements: Array[Transform3D], origin: Vector3
) -> void:
	for index: int in placements.size():
		var mesh_name := mesh_names[index % mesh_names.size()]
		var mesh := _library.mesh_named(mesh_name)
		_solid_props.add_prop(mesh_name, mesh, placements[index].translated(origin))
