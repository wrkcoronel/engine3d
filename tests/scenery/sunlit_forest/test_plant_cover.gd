extends TestCase


func test_places_beside_a_plant_are_hidden_and_the_open_ground_is_not() -> void:
	var cover := PlantCover.new()
	cover.add_points(PackedVector2Array([Vector2(1.9, -0.1), Vector2(-7.0, 4.0)]))
	assert_true(cover.hides(Vector2(1.9, -0.1)), "embaixo da planta")
	assert_true(cover.hides(Vector2(2.3, 0.2)), "ao lado, ja em outra celula")
	assert_true(cover.hides(Vector2(-7.0, 4.5)), "vale tambem no lado negativo")
	assert_true(not cover.hides(Vector2(3.2, -0.1)), "um passo adiante ja da para ver")
	assert_true(not cover.hides(Vector2(-3.0, 4.0)), "chao aberto")


func test_plants_added_later_join_the_ones_already_there() -> void:
	var cover := PlantCover.new()
	cover.add_points(PackedVector2Array([Vector2(0.5, 0.5)]))
	cover.add_points(PackedVector2Array([Vector2(1.6, 1.6)]))
	assert_true(cover.hides(Vector2(0.4, 0.4)), "a primeira continua la")
	assert_true(cover.hides(Vector2(1.7, 1.7)), "e a segunda tambem")


func test_leafy_plants_hide_things_but_trees_and_grass_do_not() -> void:
	var hiding: Array[String] = []
	for kind: PlantKind in PlantCatalog.undergrowth():
		if kind.hides_things:
			hiding.append(kind.label)
	assert_eq(hiding, ["bush", "leafy", "nettle", "fern"] as Array[String], "so folhagem alta")
