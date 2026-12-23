extends TestCase


func test_tree_between_trail_and_sun_is_removed() -> void:
	var points := PackedVector2Array([Vector2(8.0, 10.0), Vector2(8.0, 16.0)])
	var kept := _gaps().without_blockers(points)
	assert_eq(kept.size(), 1, "so a arvore na frente do sol sai")
	assert_eq(kept[0], Vector2(8.0, 16.0), "a arvore ao lado da janela fica")


func test_tree_opposite_to_the_sun_stays() -> void:
	assert_true(not _gaps().blocks_sun(Vector2(-8.0, 10.0)), "atras da trilha nao tapa o sol")


func _gaps() -> SunGaps:
	var trail := SunlitTrail.new(PackedVector2Array([Vector2.ZERO, Vector2(0.0, 20.0)]))
	return SunGaps.new(trail, Vector2.RIGHT, 20.0, 1.5)
