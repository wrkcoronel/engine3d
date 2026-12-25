class_name SunlitTerrain
extends ForestTerrain

const TRAIL_SHOULDER := 3.5
const TRAIL_DEPTH := 0.16
const TRAIL_HALF_WIDTH := 0.9
const RIM_WIDTH := 30.0
const RIM_HEIGHT := 9.0

var trail: SunlitTrail
var road: ForestRoad


func _init(size: Vector2, random_seed: int, forest_trail: SunlitTrail) -> void:
	super(size, random_seed, 0)
	trail = forest_trail
	hill_height = 3.4
	bump_height = 0.12
	plateau_height = 2.6


func add_road(forest_road: ForestRoad) -> void:
	forest_road.level(_hills_height)
	road = forest_road


func height_at(point: Vector2) -> float:
	var ground := super(point)
	var trail_distance := trail.distance_up_to(TRAIL_SHOULDER, point)
	var trail_share := 1.0 - smoothstep(TRAIL_HALF_WIDTH, TRAIL_SHOULDER, trail_distance)
	var forest_ground := ground - trail_share * TRAIL_DEPTH + _rim_height(point)
	if road == null:
		return forest_ground
	return road.leveled(point, forest_ground)


func _hills_height(point: Vector2) -> float:
	return super.height_at(point)


func edge_factor(_point: Vector2) -> float:
	return 1.0


func _rim_height(point: Vector2) -> float:
	var half_size := area_size * 0.5
	var distance_to_edge := minf(half_size.x - absf(point.x), half_size.y - absf(point.y))
	return RIM_HEIGHT * (1.0 - smoothstep(0.0, RIM_WIDTH, distance_to_edge))
