class_name ForestRoad
extends RefCounted

const HALF_WIDTH := 3.4
const FLAT_HALF_WIDTH := 4.8
const SLOPE_END := 10.0
const BED_DEPTH := 0.12
const LEVELING_REACH := 14
const WIDEST_PLANT_GAP := 4.0

var path: SunlitTrail

var _heights := PackedFloat32Array()
var _reach := Rect2()


func _init(points: PackedVector2Array) -> void:
	path = SunlitTrail.new(points)
	_reach = Rect2(points[0], Vector2.ZERO)
	for sample: int in ceili(path.length()) + 1:
		_reach = _reach.expand(path.point_at(float(sample)))
	_reach = _reach.grow(SLOPE_END)


func level(ground_height: Callable) -> void:
	var raw_heights := PackedFloat32Array()
	for sample: int in ceili(path.length()) + 1:
		var height := ground_height.call(path.point_at(float(sample))) as float
		raw_heights.append(height)
	_heights.clear()
	for sample: int in raw_heights.size():
		_heights.append(_average_around(raw_heights, sample))


func height_at(distance_along: float) -> float:
	var last_sample := _heights.size() - 1
	var before := clampi(floori(distance_along), 0, last_sample)
	var after := mini(before + 1, last_sample)
	var share := clampf(distance_along - float(before), 0.0, 1.0)
	return lerpf(_heights[before], _heights[after], share)


func leveled(point: Vector2, ground: float) -> float:
	if not _reach.has_point(point):
		return ground
	var road_distance := path.distance_to(point)
	if road_distance >= SLOPE_END:
		return ground
	var bed_height := height_at(path.distance_along_at(point)) - BED_DEPTH
	var ground_share := smoothstep(FLAT_HALF_WIDTH, SLOPE_END, road_distance)
	return lerpf(bed_height, ground, ground_share)


func without_plants_on_it(points: PackedVector2Array, spacing: float) -> PackedVector2Array:
	var closest := HALF_WIDTH + minf(spacing, WIDEST_PLANT_GAP)
	var kept := PackedVector2Array()
	for point: Vector2 in points:
		if not _reach.has_point(point) or path.distance_to(point) >= closest:
			kept.append(point)
	return kept


func _average_around(raw_heights: PackedFloat32Array, middle: int) -> float:
	var first := maxi(middle - LEVELING_REACH, 0)
	var last := mini(middle + LEVELING_REACH, raw_heights.size() - 1)
	var total := 0.0
	for sample: int in range(first, last + 1):
		total += raw_heights[sample]
	return total / float(last - first + 1)
