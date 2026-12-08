extends TestCase


func test_segments_leave_the_hole_open() -> void:
	var hole := Rect2(1.0, 1.0, 1.0, 1.0)
	var holes: Array[Rect2] = [hole]
	var pieces := HouseWalls.segments(0.0, 4.0, 0.0, 3.0, holes)
	var total_area := 0.0
	for piece: Rect2 in pieces:
		total_area += piece.size.x * piece.size.y
		var shared := piece.intersection(hole)
		assert_true(shared.size.x * shared.size.y < 0.0001, "nenhum pedaco tampa o buraco")
	assert_near(total_area, 11.0, 0.001, "parede inteira menos a janela")


func test_door_hole_has_nothing_below() -> void:
	var holes: Array[Rect2] = [Rect2(1.0, 0.0, 1.0, 2.0)]
	var pieces := HouseWalls.segments(0.0, 3.0, 0.0, 2.5, holes)
	assert_eq(pieces.size(), 3, "esquerda, direita e em cima da porta")


func test_split_at_breaks_the_piece() -> void:
	var pieces := HouseWalls.split_at(Rect2(0.0, 0.0, 4.0, 2.0), PackedFloat32Array([1.0, 3.0]))
	assert_eq(pieces.size(), 3, "tres pedacos")
	assert_near(pieces[1].size.x, 2.0, 0.001, "pedaco do meio")


func test_wall_box_sits_on_the_right_wall() -> void:
	var piece := Rect2(0.0, 1.0, 2.0, 1.0)
	var front := HouseWalls.wall_box(HouseOpening.Wall.FRONT, piece, 0.0, 0.12)
	assert_near(front.end.z, HouseLayout.HALF_WIDTH, 0.001, "fora da parede da frente")
	assert_near(
		front.position.z, HouseLayout.HALF_WIDTH - 0.12, 0.001, "dentro da parede da frente"
	)
	var west := HouseWalls.wall_box(HouseOpening.Wall.WEST, piece, 0.0, 0.12)
	assert_near(west.position.x, -HouseLayout.HALF_LENGTH, 0.001, "fora da parede oeste")
	assert_near(west.size.z, 2.0, 0.001, "parede oeste corre em z")


func test_point_on_wall_moves_inward() -> void:
	var outside := HouseWalls.point_on_wall(HouseOpening.Wall.BACK, 1.0, 1.5, 0.0)
	var inside := HouseWalls.point_on_wall(HouseOpening.Wall.BACK, 1.0, 1.5, 0.3)
	assert_near(outside.z, -HouseLayout.HALF_WIDTH, 0.001, "lado de fora")
	assert_near(inside.z - outside.z, 0.3, 0.001, "entra 30 cm na casa")
