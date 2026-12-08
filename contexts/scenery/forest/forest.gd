class_name Forest
extends Node3D

const GROUP := "forests"

@export var area_size := Vector2(120.0, 120.0)
@export var tree_count := 1300
@export var sapling_count := 2400
@export var bush_count := 5600
@export var stick_count := 2600
@export var stump_count := 140
@export var log_count := 110
@export var pit_count := 9
@export var clearing_center := Vector2(0.0, -5.0)
@export var clearing_radius := 7.0
@export var cell_size := 16.0
@export var near_distance := 35.0
@export var far_distance := 160.0
@export var darkness_fade_distance := 12.0
@export var path_half_width := 1.1
@export var random_seed := 11
@export var path_points := PackedVector2Array(
	[
		Vector2(64.0, 36.0),
		Vector2(50.0, 34.0),
		Vector2(38.0, 26.0),
		Vector2(26.0, 22.0),
		Vector2(14.0, 12.0),
		Vector2(4.0, 4.0),
		Vector2(-6.0, -2.0),
		Vector2(-18.0, -6.0),
		Vector2(-28.0, -16.0),
		Vector2(-40.0, -20.0),
		Vector2(-52.0, -30.0),
		Vector2(-64.0, -34.0),
	]
)

var _cells: Dictionary = {}
var _terrain: ForestTerrain
var _deadwood: ForestDeadwood
var _darkness: ForestDarkness


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_terrain = ForestTerrain.new(area_size, random_seed, pit_count)
	_terrain.set_clearing(clearing_center, clearing_radius)
	add_child(ForestFloor.build(_terrain))
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	for layer: ForestLayer in _build_layers():
		_plant_layer(layer, random)
	_add_deadwood()
	_add_darkness()


func local_area() -> Rect2:
	return Rect2(-area_size * 0.5, area_size)


func world_area() -> Rect2:
	var corner := local_area().position
	var flat_origin := Vector2(global_position.x, global_position.z)
	return Rect2(flat_origin + corner, area_size)


func cell_count() -> int:
	return _cells.size()


func total_count_of(label: String) -> int:
	var total := 0
	for cell_value: Variant in _cells.values():
		var cell := cell_value as ForestCell
		total += cell.count_of(label)
	return total


func clearing_world_position() -> Vector3:
	var ground := _terrain.height_at(clearing_center)
	var local_point := Vector3(clearing_center.x, ground, clearing_center.y)
	return global_transform * local_point


func terrain() -> ForestTerrain:
	return _terrain


func deadwood() -> ForestDeadwood:
	return _deadwood


func darkness() -> ForestDarkness:
	return _darkness


func _build_layers() -> Array[ForestLayer]:
	var layers: Array[ForestLayer] = []
	layers.append(ForestLayers.trees(random_seed, tree_count, near_distance, far_distance))
	layers.append(ForestLayers.saplings(random_seed, sapling_count))
	layers.append(ForestLayers.bushes(random_seed, bush_count))
	layers.append(ForestLayers.sticks(random_seed, stick_count))
	layers.append(ForestLayers.stumps(random_seed, stump_count))
	return layers


func _plant_layer(layer: ForestLayer, random: RandomNumberGenerator) -> void:
	var points := ForestScatter.scatter_points(
		local_area(), layer.count, layer.spacing, path_points, path_half_width, random
	)
	points = ForestScatter.without_clearing(points, clearing_center, clearing_radius)
	var points_by_cell := ForestScatter.group_by_cell(points, cell_size)
	for cell_key: Vector2i in points_by_cell:
		var cell_points := points_by_cell[cell_key] as PackedVector2Array
		_cell_at(cell_key).add_layer(layer, cell_points, _terrain, random)


func _cell_at(cell_key: Vector2i) -> ForestCell:
	if _cells.has(cell_key):
		return _cells[cell_key] as ForestCell
	var forest_cell := ForestCell.new()
	forest_cell.name = "Cell_%d_%d" % [cell_key.x, cell_key.y]
	add_child(forest_cell)
	_cells[cell_key] = forest_cell
	return forest_cell


func _add_deadwood() -> void:
	_deadwood = ForestDeadwood.new()
	_deadwood.name = "Deadwood"
	add_child(_deadwood)
	_deadwood.build(_terrain, log_count, path_points, path_half_width, random_seed)


func _add_darkness() -> void:
	_darkness = ForestDarkness.new()
	_darkness.name = "Darkness"
	_darkness.fade_distance = darkness_fade_distance
	add_child(_darkness)
	_darkness.setup(world_area())
