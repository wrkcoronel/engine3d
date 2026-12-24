extends TestCase

const LEVEL_GROUND := 3.0


func test_road_smooths_the_ground_under_it() -> void:
	var road := _straight_road()
	road.level(func(point: Vector2) -> float: return LEVEL_GROUND + sin(point.x))
	assert_near(road.height_at(50.0), LEVEL_GROUND, 0.2, "a rua corta os calombos")
	var bed := road.leveled(Vector2(50.0, 2.0), 9.0)
	assert_near(bed, road.height_at(50.0) - ForestRoad.BED_DEPTH, 0.01, "chao plano sob o asfalto")


func test_ground_far_from_the_road_stays_the_same() -> void:
	var road := _straight_road()
	road.level(func(_point: Vector2) -> float: return LEVEL_GROUND)
	var beyond_slope := Vector2(50.0, ForestRoad.SLOPE_END + 1.0)
	assert_near(road.leveled(beyond_slope, 9.0), 9.0, 0.001, "longe da rua o morro continua")


func test_no_plant_grows_on_the_asphalt() -> void:
	var road := _straight_road()
	var points := PackedVector2Array([Vector2(50.0, 0.0), Vector2(50.0, 3.0), Vector2(50.0, 20.0)])
	var kept := road.without_plants_on_it(points, 0.6)
	assert_eq(kept, PackedVector2Array([Vector2(50.0, 20.0)]), "so fica a planta fora da rua")


func _straight_road() -> ForestRoad:
	return ForestRoad.new(PackedVector2Array([Vector2.ZERO, Vector2(100.0, 0.0)]))
