class_name SunlitForest
extends Node3D

const EYE_HEIGHT := 0.95
const CATALOG_AREA := 180.0 * 180.0
const CATALOG_TRAIL_LENGTH := 156.0

@export var area_size := Vector2(250.0, 350.0)
@export var walkable_size := Vector2(190.0, 290.0)
@export var undergrowth_size := Vector2(216.0, 316.0)
@export var random_seed := 7
@export var night_foliage := false
@export var toward_sun := Vector2(0.469, -0.883)
@export var distance_between_sun_gaps := 18.0
@export var sun_gap_half_width := 1.6
@export var clearing_distance_along := 299.5
@export var clearing_side_offset := 5.2
@export var clearing_radius := 4.4
@export var trail_points := PackedVector2Array(
	[
		Vector2(30.0, 152.0),
		Vector2(28.0, 140.0),
		Vector2(14.0, 124.0),
		Vector2(-12.0, 112.0),
		Vector2(-34.0, 98.0),
		Vector2(-36.0, 80.0),
		Vector2(-18.0, 66.0),
		Vector2(6.0, 66.0),
		Vector2(30.0, 62.0),
		Vector2(50.0, 50.0),
		Vector2(54.0, 32.0),
		Vector2(44.0, 14.0),
		Vector2(30.0, 0.0),
		Vector2(18.0, -14.0),
		Vector2(6.0, -27.0),
		Vector2(9.0, -44.0),
		Vector2(19.0, -55.0),
		Vector2(23.0, -64.0),
		Vector2(20.0, -76.0),
		Vector2(15.0, -88.0),
		Vector2(18.0, -102.0),
	]
)
@export var road_points := PackedVector2Array(
	[
		Vector2(-106.4, 114.6),
		Vector2(-87.0, 93.7),
		Vector2(-80.0, 66.0),
		Vector2(-78.5, 39.0),
		Vector2(-78.0, 10.0),
		Vector2(-80.5, -16.0),
		Vector2(-82.0, -43.0),
		Vector2(-74.0, -73.0),
		Vector2(-52.0, -95.0),
		Vector2(-22.0, -102.5),
		Vector2(-2.0, -102.8),
		Vector2(18.0, -102.0),
		Vector2(41.0, -98.6),
		Vector2(66.8, -89.4),
		Vector2(87.0, -71.0),
		Vector2(98.6, -46.3),
	]
)

var _trail: SunlitTrail
var _road: ForestRoad
var _shoulder: RoadShoulder
var _terrain: SunlitTerrain
var _trees := TreePlanter.new()
var _undergrowth := UndergrowthPlanter.new()


func _ready() -> void:
	_trail = SunlitTrail.new(trail_points)
	_terrain = SunlitTerrain.new(area_size, random_seed, _trail)
	_terrain.set_clearing(clearing_center(), clearing_radius)
	_road = ForestRoad.new(road_points)
	_shoulder = RoadShoulder.new(_road.path, _trail)
	_terrain.add_road(_road)
	add_child(SunlitGround.build(_terrain))
	_plant_everything()
	_add_walls()


func trail() -> SunlitTrail:
	return _trail


func road() -> ForestRoad:
	return _road


func shoulder() -> RoadShoulder:
	return _shoulder


func walkable_area() -> Rect2:
	return _centered_area(walkable_size)


func ground_height_at(point: Vector3) -> float:
	return _terrain.height_at(Vector2(point.x, point.z))


func clearing_center() -> Vector2:
	var side := _trail.direction_at(clearing_distance_along).orthogonal()
	return _trail.point_at(clearing_distance_along) + side * clearing_side_offset


func clearing_position() -> Vector3:
	var center := clearing_center()
	return to_global(Vector3(center.x, _terrain.height_at(center), center.y))


func count_of(label: String) -> int:
	return _trees.count_of(label) + _undergrowth.count_of(label)


func standing_transform(distance_along: float) -> Transform3D:
	var point := _trail.point_at(distance_along)
	var direction := _trail.direction_at(distance_along)
	var ground := Vector3(point.x, _terrain.height_at(point), point.y)
	var forward := Vector3(direction.x, 0.0, direction.y)
	var facing := Basis.looking_at(forward)
	return global_transform * Transform3D(facing, ground + Vector3.UP * EYE_HEIGHT)


func place_beside_trail(distance_along: float, side_distance: float) -> Transform3D:
	var side := _trail.direction_at(distance_along).orthogonal() * signf(side_distance)
	var point := _trail.point_at(distance_along) + side * absf(side_distance)
	var ground := Vector3(point.x, _terrain.height_at(point), point.y)
	var toward_trail := Vector3(-side.x, 0.0, -side.y)
	return global_transform * Transform3D(Basis.looking_at(toward_trail), ground)


func _plant_everything() -> void:
	var library := PlantLibrary.new(night_foliage)
	_trees.name = "Trees"
	_undergrowth.name = "Undergrowth"
	_trees.setup(library, _terrain, random_seed)
	_undergrowth.setup(library, _terrain, random_seed)
	var tree_scatter := PlantScatter.new(_centered_area(area_size), _trail, random_seed)
	var sun_gaps := SunGaps.new(_trail, toward_sun, distance_between_sun_gaps, sun_gap_half_width)
	for kind: PlantKind in PlantCatalog.trees():
		_fill_whole_forest(kind)
		var points := sun_gaps.without_blockers(tree_scatter.points_for(kind))
		_trees.plant(kind, _on_open_ground(points, kind))
	var low_scatter := PlantScatter.new(_centered_area(undergrowth_size), _trail, random_seed)
	for kind: PlantKind in PlantCatalog.undergrowth():
		_fill_whole_forest(kind)
		_undergrowth.plant(kind, _on_open_ground(low_scatter.points_for(kind), kind))
	add_child(_trees)
	add_child(_undergrowth)
	_block_road_ends(library)


func _block_road_ends(library: PlantLibrary) -> void:
	var blocks := RoadBlocks.new()
	blocks.name = "RoadBlocks"
	blocks.build(library, _road, walkable_area())
	add_child(blocks)


func _fill_whole_forest(kind: PlantKind) -> void:
	var growth := area_size.x * area_size.y / CATALOG_AREA
	if kind.farthest_from_trail < INF:
		growth = _trail.length() / CATALOG_TRAIL_LENGTH
	kind.amount = roundi(kind.amount * growth)


func _on_open_ground(points: PackedVector2Array, kind: PlantKind) -> PackedVector2Array:
	var off_the_road := _road.without_plants_on_it(points, kind.spacing)
	var off_the_shoulder := _shoulder.without_plants_on_it(off_the_road, kind.spacing)
	var clear_radius := clearing_radius * 0.75
	return ForestScatter.without_clearing(off_the_shoulder, clearing_center(), clear_radius)


func _centered_area(size: Vector2) -> Rect2:
	return Rect2(-size * 0.5, size)


func _add_walls() -> void:
	var walls := StaticBody3D.new()
	walls.name = "Walls"
	add_child(walls)
	var half_size := walkable_size * 0.5
	for side: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var shape := WorldBoundaryShape3D.new()
		var reach := half_size.x if absf(side.x) > 0.5 else half_size.y
		shape.plane = Plane(-side, -reach)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		walls.add_child(collision)
