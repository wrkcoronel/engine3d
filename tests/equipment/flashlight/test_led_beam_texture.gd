extends TestCase


func test_circle_has_a_hard_edge() -> void:
	var inside := LedBeamTexture.color_at(LedBeamTexture.EDGE_START)
	var outside := LedBeamTexture.color_at(LedBeamTexture.EDGE_END)
	assert_true(inside.g > 0.3, "claro ate perto da borda")
	assert_near(outside.g, 0.0, 0.001, "preto fora do circulo")


func test_rim_is_colder_than_the_center() -> void:
	var center := LedBeamTexture.color_at(0.0)
	var rim := LedBeamTexture.color_at(0.8)
	assert_true(center.r >= center.b, "centro branco")
	assert_true(rim.b > rim.r, "borda azulada")
