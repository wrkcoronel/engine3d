extends TestCase

const OPENING_ALONG := 60.0


func test_shoulder_is_only_on_the_trail_side_before_the_opening() -> void:
	var shoulder := _shoulder()
	assert_true(shoulder.covers(Vector2(OPENING_ALONG - 4.0, 5.0), 0.0), "vaga do carro")
	assert_true(shoulder.covers(Vector2(OPENING_ALONG - 18.0, 5.0), 0.0), "comeco da manobra")
	assert_true(not shoulder.covers(Vector2(OPENING_ALONG - 4.0, -5.0), 0.0), "outro lado da rua")
	assert_true(not shoulder.covers(Vector2(OPENING_ALONG + 6.0, 5.0), 0.0), "depois da trilha")
	assert_true(not shoulder.covers(Vector2(OPENING_ALONG - 30.0, 5.0), 0.0), "longe da trilha")
	assert_true(not shoulder.covers(Vector2(OPENING_ALONG - 4.0, 9.0), 0.0), "dentro da floresta")


func test_wide_plants_stay_farther_from_the_shoulder() -> void:
	var beside := Vector2(OPENING_ALONG - 4.0, RoadShoulder.REACH + 1.0)
	var points := PackedVector2Array([beside])
	var thin_plants := _shoulder().without_plants_on_it(points, 0.5)
	var wide_plants := _shoulder().without_plants_on_it(points, 3.0)
	assert_eq(thin_plants.size(), 1, "capim pode ficar na beira do acostamento")
	assert_eq(wide_plants.size(), 0, "arvore nao encosta no acostamento")


func _shoulder() -> RoadShoulder:
	var road := SunlitTrail.new(PackedVector2Array([Vector2.ZERO, Vector2(120.0, 0.0)]))
	var trail_start := Vector2(OPENING_ALONG, 40.0)
	var trail_end := Vector2(OPENING_ALONG, 0.0)
	var trail := SunlitTrail.new(PackedVector2Array([trail_start, trail_end]))
	return RoadShoulder.new(road, trail)
