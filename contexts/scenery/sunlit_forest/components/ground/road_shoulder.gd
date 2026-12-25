class_name RoadShoulder
extends RefCounted

const LENGTH := 20.0
const REACH := 6.6
const TRAIL_LOOK_BACK := 5.0

var _road: SunlitTrail
var _opening := Vector2.ZERO
var _opening_along := 0.0
var _toward_trail := Vector2.ZERO


func _init(road: SunlitTrail, trail: SunlitTrail) -> void:
	_road = road
	_opening = trail.point_at(trail.length())
	_opening_along = road.distance_along_at(_opening)
	_toward_trail = _opening.direction_to(trail.point_at(trail.length() - TRAIL_LOOK_BACK))


func covers(point: Vector2, margin: float) -> bool:
	if point.distance_to(_opening) > LENGTH + REACH + margin * 2.0:
		return false
	if (point - _opening).dot(_toward_trail) < 0.0:
		return false
	if _road.distance_to(point) >= REACH + margin:
		return false
	var before_opening := _opening_along - _road.distance_along_at(point)
	if before_opening < -margin:
		return false
	return before_opening <= LENGTH + margin


func without_plants_on_it(points: PackedVector2Array, spacing: float) -> PackedVector2Array:
	var margin := minf(spacing, ForestRoad.WIDEST_PLANT_GAP)
	var kept := PackedVector2Array()
	for point: Vector2 in points:
		if not covers(point, margin):
			kept.append(point)
	return kept
