class_name SunGaps
extends RefCounted

const GAP_LENGTH := 26.0

var _gap_centers := PackedVector2Array()
var _toward_sun := Vector2.ZERO
var _half_width := 0.0


func _init(
	trail: SunlitTrail, toward_sun: Vector2, distance_between_gaps: float, half_width: float
) -> void:
	_toward_sun = toward_sun.normalized()
	_half_width = half_width
	var distance_along := distance_between_gaps * 0.5
	while distance_along < trail.length():
		_gap_centers.append(trail.point_at(distance_along))
		distance_along += distance_between_gaps


func blocks_sun(point: Vector2) -> bool:
	for gap_center: Vector2 in _gap_centers:
		var gap_end := gap_center + _toward_sun * GAP_LENGTH
		var closest := Geometry2D.get_closest_point_to_segment(point, gap_center, gap_end)
		if point.distance_to(closest) < _half_width:
			return true
	return false


func without_blockers(points: PackedVector2Array) -> PackedVector2Array:
	var kept := PackedVector2Array()
	for point: Vector2 in points:
		if not blocks_sun(point):
			kept.append(point)
	return kept
