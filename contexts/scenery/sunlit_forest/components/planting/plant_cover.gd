class_name PlantCover
extends RefCounted

const CELL_SIZE := 2.0
const HIDING_GAP := 0.8

var _points_by_cell := {}


func add_points(points: PackedVector2Array) -> void:
	for point: Vector2 in points:
		var cell := _cell_of(point)
		var cell_points := _points_in(cell)
		cell_points.append(point)
		_points_by_cell[cell] = cell_points


func hides(point: Vector2) -> bool:
	var center := _cell_of(point)
	for column: int in range(center.x - 1, center.x + 2):
		for row: int in range(center.y - 1, center.y + 2):
			if _has_plant_near(point, Vector2i(column, row)):
				return true
	return false


func _has_plant_near(point: Vector2, cell: Vector2i) -> bool:
	for plant: Vector2 in _points_in(cell):
		if plant.distance_to(point) < HIDING_GAP:
			return true
	return false


func _points_in(cell: Vector2i) -> PackedVector2Array:
	if not _points_by_cell.has(cell):
		return PackedVector2Array()
	return _points_by_cell[cell]


func _cell_of(point: Vector2) -> Vector2i:
	return Vector2i((point / CELL_SIZE).floor())
