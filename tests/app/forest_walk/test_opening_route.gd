extends TestCase

const FLAT_HEIGHT := 2.0
const HALF_CAR_WIDTH := 0.85
const HALF_CAR_LENGTH := 2.2


func test_car_starts_on_the_right_lane() -> void:
	var road := _straight_road()
	var route := _route(road)
	var start := route.point_at(0.0)
	assert_near(start.y, OpeningRoute.LANE_OFFSET, 0.05, "anda na faixa da direita")
	assert_near(start.x, OpeningRoute.START_ALONG_ROAD, 0.05, "comeca perto da ponta da rua")


func test_car_stops_off_the_road_and_parallel_to_it() -> void:
	var road := _straight_road()
	var route := _route(road)
	var finish := route.point_at(route.length())
	assert_near(finish.y, OpeningRoute.SHOULDER_OFFSET, 0.05, "para no acostamento da direita")
	assert_true(finish.y - HALF_CAR_WIDTH > ForestRoad.HALF_WIDTH, "o carro sai todo do asfalto")
	var forward := -route.pose_at(route.length()).basis.z
	assert_near(forward.x, 1.0, 0.01, "fica de lado com a pista, pronto para voltar")


func test_parked_car_leaves_the_trail_open() -> void:
	var route := _route(_straight_road())
	var car_front := route.point_at(route.length()).x + HALF_CAR_LENGTH
	assert_true(car_front < _trail().point_at(_trail().length()).x - 1.0, "a trilha fica livre")


func test_car_faces_the_way_it_moves() -> void:
	var route := _route(_straight_road())
	var pose := route.pose_at(20.0)
	assert_near(-pose.basis.z.x, 1.0, 0.01, "de frente para a estrada")
	assert_near(pose.basis.y.y, 1.0, 0.01, "em pe no chao plano")


func _route(road: ForestRoad) -> OpeningRoute:
	var flat_ground := func(_place: Vector3) -> float: return FLAT_HEIGHT
	return OpeningRoute.new(road, _trail(), flat_ground)


func _trail() -> SunlitTrail:
	return SunlitTrail.new(PackedVector2Array([Vector2(100.0, 60.0), Vector2(100.0, 0.0)]))


func _straight_road() -> ForestRoad:
	var road := ForestRoad.new(PackedVector2Array([Vector2.ZERO, Vector2(180.0, 0.0)]))
	road.level(func(_point: Vector2) -> float: return FLAT_HEIGHT)
	return road
