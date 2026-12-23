extends TestCase

const AREA_SIZE := Vector2(120.0, 120.0)


func test_edges_meet_the_field() -> void:
	var terrain := ForestTerrain.new(AREA_SIZE, 11, 6)
	var edge_height := terrain.height_at(Vector2(60.0, 10.0))
	assert_near(edge_height, ForestTerrain.BORDER_LIFT, 0.001, "na borda fica no nivel do campo")


func test_ground_never_goes_below_the_field() -> void:
	var terrain := ForestTerrain.new(AREA_SIZE, 11, 6)
	var lowest := INF
	var highest := -INF
	for row: int in range(-60, 61, 3):
		for column: int in range(-60, 61, 3):
			var height := terrain.height_at(Vector2(float(column), float(row)))
			lowest = minf(lowest, height)
			highest = maxf(highest, height)
	assert_true(lowest >= ForestTerrain.BORDER_LIFT - 0.001, "nunca abaixo do campo")
	assert_true(highest > 1.5, "tem morros")


func test_pits_dig_into_the_ground() -> void:
	var terrain := ForestTerrain.new(AREA_SIZE, 11, 6)
	var pit_center := terrain.pit_centers()[0]
	assert_true(terrain.pit_depth_at(pit_center) > 1.3, "o buraco e fundo no centro")
	var far_point := pit_center + Vector2(30.0, 0.0)
	var depth_far := ForestTerrain.new(AREA_SIZE, 11, 0).pit_depth_at(far_point)
	assert_near(depth_far, 0.0, 0.001, "sem buraco, nada e cavado")


func test_same_seed_gives_same_ground() -> void:
	var first := ForestTerrain.new(AREA_SIZE, 5, 4)
	var second := ForestTerrain.new(AREA_SIZE, 5, 4)
	var point := Vector2(12.0, -7.0)
	assert_near(first.height_at(point), second.height_at(point), 0.0001, "mesmo chao")


func test_normal_points_up() -> void:
	var terrain := ForestTerrain.new(AREA_SIZE, 11, 6)
	var normal := terrain.normal_at(Vector2(3.0, 4.0))
	assert_true(normal.y > 0.5, "a encosta nao e um paredao")
	assert_near(normal.length(), 1.0, 0.001, "normal tem tamanho 1")


func test_floor_matches_the_terrain() -> void:
	var terrain := ForestTerrain.new(Vector2(20.0, 20.0), 3, 1)
	var ground := ForestFloor.build(terrain, null)
	spawn(ground)
	var collision := ground.get_node("Collision") as CollisionShape3D
	var shape := collision.shape as HeightMapShape3D
	assert_eq(shape.map_width, 21, "um ponto por metro")
	var first_height := shape.map_data[0]
	var corner_height := terrain.height_at(Vector2(-10.0, -10.0))
	assert_near(first_height, corner_height, 0.001, "colisao segue o chao")
