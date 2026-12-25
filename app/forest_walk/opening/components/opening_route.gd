class_name OpeningRoute
extends RefCounted

const START_ALONG_ROAD := 34.0
const LANE_OFFSET := 1.45
const SHOULDER_OFFSET := 5.0
const POINT_STEP := 1.0
const STOPS_BEFORE_MOUTH := 4.0
const PULLS_OVER_WITHIN := 15.0
const STRAIGHT_AT_THE_END := 1.0
const HALF_WHEELBASE := 1.2
const HALF_TRACK := 0.65
const ASPHALT_FADE := 0.8
const ASPHALT_LIFT := 0.03

var mouth_along := 0.0

var _curve := Curve2D.new()
var _road: ForestRoad
var _ground_height: Callable


func _init(road: ForestRoad, trail: SunlitTrail, ground_height: Callable) -> void:
	_road = road
	_ground_height = ground_height
	_curve.bake_interval = 0.25
	mouth_along = road.path.distance_along_at(trail.point_at(trail.length()))
	_draw_until(mouth_along - STOPS_BEFORE_MOUTH)


func length() -> float:
	return _curve.get_baked_length()


func point_at(distance: float) -> Vector2:
	return _curve.sample_baked(distance, true)


func distance_at(point: Vector2) -> float:
	return _curve.get_closest_offset(point)


func pose_at(distance: float) -> Transform3D:
	var front := _on_the_ground(point_at(minf(distance + HALF_WHEELBASE, length())))
	var rear := _on_the_ground(point_at(maxf(distance - HALF_WHEELBASE, 0.0)))
	var forward := rear.direction_to(front)
	var flat_side := forward.cross(Vector3.UP).normalized() * HALF_TRACK
	var middle := (front + rear) * 0.5
	var right := _on_the_ground(_flat(middle + flat_side))
	var left := _on_the_ground(_flat(middle - flat_side))
	var up := left.direction_to(right).cross(forward).normalized()
	return Transform3D(Basis.looking_at(forward, up), middle)


func _draw_until(stop_along: float) -> void:
	var points := PackedVector2Array()
	var step_count := ceili((stop_along - START_ALONG_ROAD) / POINT_STEP)
	for step: int in step_count + 1:
		var along := lerpf(START_ALONG_ROAD, stop_along, float(step) / step_count)
		points.append(_place_on_the_right(along, _side_offset(stop_along - along)))
	for index: int in points.size():
		var previous_point := points[maxi(index - 1, 0)]
		var next_point := points[mini(index + 1, points.size() - 1)]
		var handle := (next_point - previous_point) / 6.0
		_curve.add_point(points[index], -handle, handle)


func _side_offset(distance_left: float) -> float:
	var still_on_the_lane := smoothstep(STRAIGHT_AT_THE_END, PULLS_OVER_WITHIN, distance_left)
	return lerpf(SHOULDER_OFFSET, LANE_OFFSET, still_on_the_lane)


func _place_on_the_right(along: float, offset: float) -> Vector2:
	var right := -_road.path.direction_at(along).orthogonal()
	return _road.path.point_at(along) + right * offset


func _on_the_ground(point: Vector2) -> Vector3:
	var place := Vector3(point.x, 0.0, point.y)
	var ground := _ground_height.call(place) as float
	var asphalt := _road.height_at(_road.path.distance_along_at(point)) + ASPHALT_LIFT
	var edge := ForestRoad.HALF_WIDTH
	var off_road := smoothstep(edge - ASPHALT_FADE, edge, _road.path.distance_to(point))
	place.y = lerpf(asphalt, ground, off_road)
	return place


func _flat(place: Vector3) -> Vector2:
	return Vector2(place.x, place.z)
