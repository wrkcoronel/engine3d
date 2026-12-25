extends TestCase


func test_distance_is_zero_on_the_trail() -> void:
	var trail := _straight_trail()
	assert_near(trail.distance_to(Vector2(0.0, 5.0)), 0.0, 0.01, "ponto em cima da trilha")


func test_distance_grows_to_the_side() -> void:
	var trail := _straight_trail()
	assert_near(trail.distance_to(Vector2(3.0, 5.0)), 3.0, 0.01, "ponto a 3 m da trilha")


func test_direction_follows_the_points() -> void:
	var direction := _straight_trail().direction_at(10.0)
	assert_near(direction.y, 1.0, 0.01, "trilha reta aponta para frente")


func test_terrain_is_lower_on_the_trail() -> void:
	var trail := _straight_trail()
	var terrain := SunlitTerrain.new(Vector2(180.0, 180.0), 7, trail)
	var flat_trail := SunlitTrail.new(PackedVector2Array([Vector2(80.0, 0.0), Vector2(80.0, 1.0)]))
	var untouched := SunlitTerrain.new(Vector2(180.0, 180.0), 7, flat_trail)
	var point := Vector2(0.0, 10.0)
	var lowered := untouched.height_at(point) - terrain.height_at(point)
	assert_near(lowered, SunlitTerrain.TRAIL_DEPTH, 0.01, "a trilha afunda o chao")


func test_near_lookup_gives_the_same_distance() -> void:
	var trail := SunlitTrail.new(
		PackedVector2Array([Vector2(-30.0, 40.0), Vector2(10.0, 5.0), Vector2(-15.0, -40.0)])
	)
	for row: int in range(-60, 61, 3):
		for column: int in range(-60, 61, 3):
			var point := Vector2(column + 0.3, row + 0.7)
			for limit: float in [1.0, 3.5, 8.0, SunlitTrail.NEAR_REACH, 30.0]:
				var expected := minf(trail.distance_to(point), limit)
				var found := trail.distance_up_to(limit, point)
				assert_near(found, expected, 0.0001, "distancia igual com e sem o atalho")


func _straight_trail() -> SunlitTrail:
	return SunlitTrail.new(PackedVector2Array([Vector2.ZERO, Vector2(0.0, 20.0)]))
