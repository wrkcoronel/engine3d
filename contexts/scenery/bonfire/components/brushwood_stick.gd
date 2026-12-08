class_name BrushwoodStick
extends RefCounted

var start := Vector3.ZERO
var end := Vector3.UP
var start_radius := 0.03
var end_radius := 0.015
var heat := 0.0
var sides := 5


static func create(
	stick_start: Vector3,
	stick_end: Vector3,
	stick_start_radius: float,
	stick_end_radius: float,
	stick_heat: float,
	stick_sides: int
) -> BrushwoodStick:
	var stick := BrushwoodStick.new()
	stick.start = stick_start
	stick.end = stick_end
	stick.start_radius = stick_start_radius
	stick.end_radius = stick_end_radius
	stick.heat = clampf(stick_heat, 0.0, 1.0)
	stick.sides = stick_sides
	return stick


func length() -> float:
	return start.distance_to(end)


func direction() -> Vector3:
	return (end - start).normalized()


func point_at(fraction: float) -> Vector3:
	return start.lerp(end, fraction)


func highest_point() -> float:
	return maxf(start.y, end.y)
