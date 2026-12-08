extends TestCase

const THIN_RADIUS := 0.05
const TWIG_OVERHANG := 0.6


func test_pile_is_made_of_many_thin_sticks() -> void:
	var sticks := BrushwoodLayout.sticks(5)
	var thin_count := 0
	for stick: BrushwoodStick in sticks:
		if stick.start_radius < THIN_RADIUS:
			thin_count += 1
	assert_true(sticks.size() > 300, "monte cheio de galhos")
	assert_true(thin_count > sticks.size() * 0.9, "quase tudo e galho fino")


func test_sticks_stay_on_the_ground_around_the_fire() -> void:
	var farthest_allowed := BrushwoodLayout.GROUND_STICK_REACH + TWIG_OVERHANG
	var farthest := 0.0
	var lowest := INF
	for stick: BrushwoodStick in BrushwoodLayout.sticks(5):
		var start_distance := _flat_distance(stick.start)
		var end_distance := _flat_distance(stick.end)
		var farther_end := maxf(start_distance, end_distance)
		var lower_end := minf(stick.start.y, stick.end.y)
		farthest = maxf(farthest, farther_end)
		lowest = minf(lowest, lower_end)
	assert_true(farthest <= farthest_allowed, "nenhum galho foge da fogueira")
	assert_true(lowest >= 0.0, "nenhum galho entra no chao")


func test_core_sticks_rise_into_the_flames() -> void:
	var highest := 0.0
	for stick: BrushwoodStick in BrushwoodLayout.sticks(5):
		highest = maxf(highest, stick.highest_point())
	assert_true(highest > 1.4, "galhos do meio sobem dentro do fogo")


func test_heat_stays_between_cold_and_burning() -> void:
	var coldest := INF
	var hottest := -INF
	for stick: BrushwoodStick in BrushwoodLayout.sticks(5):
		coldest = minf(coldest, stick.heat)
		hottest = maxf(hottest, stick.heat)
	assert_true(coldest >= 0.0, "calor nunca fica negativo")
	assert_true(hottest <= 1.0, "calor nunca passa do maximo")


func test_middle_of_the_pile_burns_hotter_than_the_edge() -> void:
	var middle_heats: Array[float] = []
	var edge_heats: Array[float] = []
	for stick: BrushwoodStick in BrushwoodLayout.sticks(5):
		var middle_point := stick.point_at(0.5)
		var middle_distance := _flat_distance(middle_point)
		if middle_distance < 0.7:
			middle_heats.append(stick.heat)
		if middle_distance > 1.8:
			edge_heats.append(stick.heat)
	assert_true(middle_heats.size() > 0, "tem galho no meio")
	assert_true(edge_heats.size() > 0, "tem galho na beira")
	var middle_average := _average(middle_heats)
	var edge_average := _average(edge_heats)
	assert_true(middle_average > edge_average, "o meio queima mais que a beira")


func test_same_seed_builds_the_same_pile() -> void:
	var first := BrushwoodLayout.sticks(7)
	var again := BrushwoodLayout.sticks(7)
	var other := BrushwoodLayout.sticks(8)
	assert_eq(first.size(), again.size(), "mesma quantidade de galhos")
	var first_log_start := first[0].start
	var again_log_start := again[0].start
	var other_log_start := other[0].start
	assert_true(first_log_start.is_equal_approx(again_log_start), "mesma semente, mesmo galho")
	assert_true(not first_log_start.is_equal_approx(other_log_start), "outra semente, outra pilha")


func test_heap_is_a_dome() -> void:
	var top := BrushwoodLayout.heap_height_at(0.0)
	var halfway := BrushwoodLayout.heap_height_at(BrushwoodLayout.HEAP_RADIUS * 0.5)
	var rim := BrushwoodLayout.heap_height_at(BrushwoodLayout.HEAP_RADIUS)
	var outside := BrushwoodLayout.heap_height_at(BrushwoodLayout.HEAP_RADIUS * 2.0)
	assert_near(top, BrushwoodLayout.HEAP_HEIGHT, 0.001, "mais alto no meio")
	assert_true(halfway < top, "desce do meio")
	assert_true(halfway > rim, "desce ate a beira")
	assert_near(rim, 0.0, 0.001, "encosta no chao na beira")
	assert_near(outside, 0.0, 0.001, "fora do monte fica no chao")


func _flat_distance(point: Vector3) -> float:
	return Vector2(point.x, point.z).length()


func _average(values: Array[float]) -> float:
	var total := 0.0
	for value: float in values:
		total += value
	return total / float(values.size())
