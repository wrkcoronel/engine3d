extends TestCase

const ROAD_BEFORE_THE_TRAIL := 220.0
const ROAD_AFTER_THE_TRAIL := 50.0
const TIGHTEST_TURN_RADIUS := 35.0
const TURN_STEP := 4.0
const LEAST_GROUND_BEHIND_THE_END := 15.0
const CAR_TURNING_ROOM := 6.0
const TRAIL_ARRIVAL := 40.0
const LEAST_FOREST_BETWEEN := 30.0

var _area := Rect2()
var _walkable := Rect2()
var _road: SunlitTrail
var _trail: SunlitTrail


func test_road_is_long_before_the_trail() -> void:
	_read_layout()
	var mouth := _trail.point_at(_trail.length())
	assert_near(_road.distance_to(mouth), 0.0, 0.1, "a trilha termina na rua")
	assert_true(_walkable.has_point(mouth), "da para chegar na rua a pe")
	var mouth_along := _road.distance_along_at(mouth)
	var ends := RoadBlocks.distances_along(_road, _walkable)
	var road_before := mouth_along - ends.x - CAR_TURNING_ROOM
	var road_after := ends.y - CAR_TURNING_ROOM - mouth_along
	assert_true(road_before > ROAD_BEFORE_THE_TRAIL, "tem rua para o carro chegar")
	assert_true(road_after > ROAD_AFTER_THE_TRAIL, "a rua continua depois da trilha")
	assert_true(_road.direction_at(mouth_along).x > 0.95, "passa na trilha indo para o leste")


func test_drivable_road_stays_inside_the_walls() -> void:
	_read_layout()
	var ends := RoadBlocks.distances_along(_road, _walkable)
	var asphalt_area := _walkable.grow(-ForestRoad.HALF_WIDTH)
	for sample: int in range(ceili(ends.x), floori(ends.y)):
		var point := _road.point_at(float(sample))
		assert_true(asphalt_area.has_point(point), "nenhuma parede invisivel na rua")


func test_trail_and_road_only_meet_at_the_mouth() -> void:
	_read_layout()
	for sample: int in floori(_trail.length() - TRAIL_ARRIVAL):
		var gap := _road.distance_to(_trail.point_at(float(sample)))
		assert_true(gap > LEAST_FOREST_BETWEEN, "tem floresta entre a trilha e a rua")


func test_road_crosses_the_walkable_map_and_ends_inside_the_forest() -> void:
	_read_layout()
	var west_end := _road.point_at(0.0)
	var east_end := _road.point_at(_road.length())
	assert_true(west_end.x < _walkable.position.x, "passa do limite de um lado")
	assert_true(east_end.x > _walkable.end.x, "passa do limite do outro lado")
	var closed_area := _area.grow(-LEAST_GROUND_BEHIND_THE_END)
	assert_true(closed_area.has_point(west_end), "tem floresta atras da ponta oeste")
	assert_true(closed_area.has_point(east_end), "tem floresta atras da ponta leste")


func test_road_turns_gently() -> void:
	_read_layout()
	var distance_along := TURN_STEP
	while distance_along < _road.length() - TURN_STEP:
		var here := _road.point_at(distance_along)
		var arriving := _road.point_at(distance_along - TURN_STEP).direction_to(here)
		var leaving := here.direction_to(_road.point_at(distance_along + TURN_STEP))
		var turn := absf(arriving.angle_to(leaving))
		assert_true(turn < TURN_STEP / TIGHTEST_TURN_RADIUS, "curva suave para o carro")
		distance_along += TURN_STEP


func _read_layout() -> void:
	var forest := SunlitForest.new()
	_area = Rect2(-forest.area_size * 0.5, forest.area_size)
	_walkable = forest.walkable_area()
	_road = SunlitTrail.new(forest.road_points)
	_trail = SunlitTrail.new(forest.trail_points)
	forest.free()
