class_name SunlitForest
extends Node3D

const EYE_HEIGHT := 0.95

@export var area_size := Vector2(180.0, 180.0)
@export var walkable_size := Vector2(126.0, 126.0)
@export var undergrowth_size := Vector2(156.0, 156.0)
@export var random_seed := 7
@export var night_foliage := false
@export var toward_sun := Vector2(0.469, -0.883)
@export var distance_between_sun_gaps := 18.0
@export var sun_gap_half_width := 1.6
@export var clearing_distance_along := 51.0
@export var clearing_side_offset := 5.2
@export var clearing_radius := 4.4
@export var trail_points := PackedVector2Array(
	[
		Vector2(5.0, 66.0),
		Vector2(3.0, 57.0),
		Vector2(-6.0, 44.0),
		Vector2(-3.0, 28.0),
		Vector2(9.0, 14.0),
		Vector2(11.0, -2.0),
		Vector2(0.0, -16.0),
		Vector2(-12.0, -29.0),
		Vector2(-9.0, -46.0),
		Vector2(1.0, -57.0),
		Vector2(5.0, -66.0),
	]
)

var _trail: SunlitTrail
var _terrain: SunlitTerrain
var _trees := TreePlanter.new()
var _undergrowth := UndergrowthPlanter.new()


func _ready() -> void:
	_trail = SunlitTrail.new(trail_points)
	_terrain = SunlitTerrain.new(area_size, random_seed, _trail)
	_terrain.set_clearing(clearing_center(), clearing_radius)
	add_child(SunlitGround.build(_terrain))
	_plant_everything()
	_add_walls()


func trail() -> SunlitTrail:
	return _trail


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


func _plant_everything() -> void:
	var library := PlantLibrary.new(night_foliage)
	_trees.name = "Trees"
	_undergrowth.name = "Undergrowth"
	add_child(_trees)
	add_child(_undergrowth)
	_trees.setup(library, _terrain, random_seed)
	_undergrowth.setup(library, _terrain, random_seed)
	var tree_scatter := PlantScatter.new(_centered_area(area_size), _trail, random_seed)
	var sun_gaps := SunGaps.new(_trail, toward_sun, distance_between_sun_gaps, sun_gap_half_width)
	for kind: PlantKind in PlantCatalog.trees():
		var points := tree_scatter.points_for(kind)
		_trees.plant(kind, _outside_clearing(sun_gaps.without_blockers(points)))
	var low_scatter := PlantScatter.new(_centered_area(undergrowth_size), _trail, random_seed)
	for kind: PlantKind in PlantCatalog.undergrowth():
		_undergrowth.plant(kind, _outside_clearing(low_scatter.points_for(kind)))


func _outside_clearing(points: PackedVector2Array) -> PackedVector2Array:
	return ForestScatter.without_clearing(points, clearing_center(), clearing_radius * 0.75)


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
