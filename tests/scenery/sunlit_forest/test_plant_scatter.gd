extends TestCase

const AREA := Rect2(-40.0, -40.0, 80.0, 80.0)


func test_plants_keep_away_from_the_trail() -> void:
	var trail := _trail()
	var kind := _kind().with_trail_band(3.0, INF)
	var points := PlantScatter.new(AREA, trail, 1).points_for(kind)
	assert_eq(points.size(), 60, "plantou tudo o que foi pedido")
	for point: Vector2 in points:
		assert_true(trail.distance_to(point) >= 3.0, "planta fora da trilha")


func test_plants_respect_spacing() -> void:
	var points := PlantScatter.new(AREA, _trail(), 1).points_for(_kind())
	for first_index: int in points.size():
		for second_index: int in range(first_index + 1, points.size()):
			var distance := points[first_index].distance_to(points[second_index])
			assert_true(distance >= 2.0, "distancia minima entre plantas")


func test_verge_stays_beside_the_trail() -> void:
	var trail := _trail()
	var kind := _kind().with_trail_band(1.0, 5.0)
	for point: Vector2 in PlantScatter.new(AREA, trail, 1).points_for(kind):
		assert_true(trail.distance_to(point) <= 5.01, "capim da beira fica perto da trilha")


func _trail() -> SunlitTrail:
	return SunlitTrail.new(PackedVector2Array([Vector2(0.0, -40.0), Vector2(0.0, 40.0)]))


func _kind() -> PlantKind:
	return PlantKind.new("teste", [], []).with_amount(60, 2.0)
