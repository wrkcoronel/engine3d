extends TestCase

const AREA := Rect2(-20.0, -20.0, 40.0, 40.0)


func _straight_path() -> PackedVector2Array:
	return PackedVector2Array([Vector2(-20.0, 0.0), Vector2(20.0, 0.0)])


func test_points_stay_inside_the_area() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 3
	var points := ForestScatter.scatter_points(AREA, 80, 2.0, _straight_path(), 1.5, random)
	assert_true(points.size() > 40, "planta boa parte das arvores pedidas")
	var all_inside := true
	for point: Vector2 in points:
		if not AREA.has_point(point):
			all_inside = false
	assert_true(all_inside, "nenhuma arvore fora da area")


func test_points_keep_the_minimum_spacing() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var spacing := 2.5
	var points := ForestScatter.scatter_points(AREA, 60, spacing, PackedVector2Array(), 0.0, random)
	var closest := INF
	for first_index: int in points.size():
		for second_index: int in range(first_index + 1, points.size()):
			var distance := points[first_index].distance_to(points[second_index])
			closest = minf(closest, distance)
	assert_true(closest >= spacing, "duas arvores nunca ficam coladas")


func test_path_stays_clear() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 9
	var half_width := 1.5
	var points := ForestScatter.scatter_points(AREA, 120, 1.0, _straight_path(), half_width, random)
	var touches_path := false
	for point: Vector2 in points:
		if absf(point.y) < half_width:
			touches_path = true
	assert_true(not touches_path, "a trilha fica livre")


func test_is_on_path_checks_distance_to_segment() -> void:
	var path := _straight_path()
	assert_true(ForestScatter.is_on_path(Vector2(5.0, 0.5), path, 1.0), "perto da trilha")
	assert_true(not ForestScatter.is_on_path(Vector2(5.0, 3.0), path, 1.0), "longe da trilha")


func test_group_by_cell_splits_points() -> void:
	var points := PackedVector2Array([Vector2(1.0, 1.0), Vector2(2.0, 3.0), Vector2(-1.0, 1.0)])
	var groups := ForestScatter.group_by_cell(points, 16.0)
	assert_eq(groups.size(), 2, "duas celulas")
	var positive_cell := groups[Vector2i(0, 0)] as PackedVector2Array
	assert_eq(positive_cell.size(), 2, "dois pontos na celula 0,0")
	assert_eq(
		ForestScatter.cell_of(Vector2(-1.0, 1.0), 16.0), Vector2i(-1, 0), "negativo vai para -1"
	)
