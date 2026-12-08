extends TestCase


func test_rooms_fit_inside_the_trailer_without_overlap() -> void:
	var inside := Rect2(
		HouseLayout.inner_min_x(),
		HouseLayout.inner_min_z(),
		HouseLayout.inner_max_x() - HouseLayout.inner_min_x(),
		HouseLayout.inner_max_z() - HouseLayout.inner_min_z()
	)
	var rooms := HouseLayout.rooms()
	assert_eq(rooms.size(), 5, "sala, cozinha, banheiro, corredor e quarto")
	var room_names := rooms.keys()
	for first_index: int in range(room_names.size()):
		var first := rooms[room_names[first_index]] as Rect2
		assert_true(inside.encloses(first), "%s cabe na casa" % room_names[first_index])
		for second_index: int in range(first_index + 1, room_names.size()):
			var second := rooms[room_names[second_index]] as Rect2
			var shared := first.intersection(second)
			var shared_area := shared.size.x * shared.size.y
			assert_true(shared_area < 0.0001, "comodos nao se sobrepoem")


func test_ceiling_and_doors_fit_the_player() -> void:
	assert_true(
		HouseLayout.ROOM_HEIGHT > HouseLayout.PLAYER_HEIGHT + 0.3, "teto mais alto que o jogador"
	)
	var player_width := HouseLayout.PLAYER_RADIUS * 2.0
	for label: String in ["front_door", "back_slider"]:
		var door := HouseLayout.opening(label)
		assert_true(door.is_door(), "%s comeca no chao" % label)
		assert_true(door.width > player_width + 0.1, "%s cabe o jogador" % label)
		assert_true(door.height > HouseLayout.PLAYER_HEIGHT, "%s e mais alta que o jogador" % label)
	var bath_door := HousePartitions.BATH_DOOR_TO_X - HousePartitions.BATH_DOOR_FROM_X
	assert_true(bath_door > player_width + 0.1, "porta do banheiro cabe o jogador")
	var bedroom_door := HousePartitions.BEDROOM_DOOR_TO_Z - HousePartitions.BEDROOM_DOOR_FROM_Z
	assert_true(bedroom_door > player_width + 0.1, "porta do quarto cabe o jogador")


func test_openings_stay_inside_their_walls() -> void:
	for opening: HouseOpening in HouseLayout.openings():
		var span := HouseLayout.wall_span(opening.wall)
		assert_true(
			opening.along_min() > span.x, "%s nao passa do comeco da parede" % opening.label
		)
		assert_true(opening.along_max() < span.y, "%s nao passa do fim da parede" % opening.label)
		assert_true(
			opening.top_y() < HouseLayout.ceiling_y(), "%s fica abaixo do teto" % opening.label
		)


func test_wall_finish_follows_the_room() -> void:
	var front := HouseOpening.Wall.FRONT
	var back := HouseOpening.Wall.BACK
	assert_eq(HouseLayout.skin_material(back, 3.5), "bath_wall", "parede do banheiro")
	assert_eq(HouseLayout.skin_material(front, 3.5), "wallpaper", "parede do corredor")
	assert_eq(HouseLayout.skin_material(front, 6.0), "bedroom_wall", "parede do quarto")
	assert_eq(HouseLayout.skin_material(back, -4.0), "wallpaper", "parede da sala")


func test_steps_are_low_enough_to_climb() -> void:
	var rise := HousePorches.STEP_RISE
	assert_true(rise < HouseLayout.PLAYER_STEP_HEIGHT, "degrau sobe sem pular")
	var top_gap := HouseLayout.FLOOR_TOP - HousePorches.DECK_TOP
	assert_true(top_gap < HouseLayout.PLAYER_STEP_HEIGHT, "da varanda para dentro sem pular")
