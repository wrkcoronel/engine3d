extends TestCase


func test_all_four_weapons_are_carried() -> void:
	var arsenal := GunArsenal.new()
	assert_eq(arsenal.weapons.size(), 4, "o personagem leva as quatro armas")
	assert_eq(arsenal.ammo.size(), 4, "cada arma tem a sua municao")


func test_wheel_wraps_around() -> void:
	var arsenal := GunArsenal.new()
	assert_eq(arsenal.neighbor_index(3, 1), 0, "depois da ultima volta para a primeira")
	assert_eq(arsenal.neighbor_index(0, -1), 3, "antes da primeira vem a ultima")


func test_each_weapon_keeps_its_own_ammo() -> void:
	var arsenal := GunArsenal.new()
	arsenal.current_ammo().consume_round()
	arsenal.current_index = 1
	assert_true(
		arsenal.current_ammo().is_full(), "a espingarda nao perde bala pelo tiro da pistola"
	)


func test_lost_weapon_is_skipped_until_recovered() -> void:
	var arsenal := GunArsenal.new()
	arsenal.lose(1)
	assert_true(not arsenal.has_weapon(1), "arma perdida nao pode ser sacada")
	assert_eq(arsenal.neighbor_index(0, 1), 2, "a roda para cima pula a arma perdida")
	assert_eq(arsenal.neighbor_index(2, -1), 0, "a roda para baixo tambem pula")
	arsenal.recover(1)
	assert_true(arsenal.has_weapon(1), "depois de pegar ela volta")
	assert_eq(arsenal.neighbor_index(0, 1), 1, "e volta para a roda")


func test_losing_a_weapon_keeps_its_ammo() -> void:
	var arsenal := GunArsenal.new()
	arsenal.current_ammo().consume_round()
	var loaded := arsenal.current_ammo().loaded
	arsenal.lose(0)
	arsenal.recover(0)
	assert_eq(arsenal.ammo[0].loaded, loaded, "a municao fica guardada com a arma")


func test_neighbor_without_any_weapon_is_the_same_one() -> void:
	var arsenal := GunArsenal.new()
	for weapon_index: int in arsenal.weapons.size():
		arsenal.lose(weapon_index)
	assert_eq(arsenal.neighbor_index(2, 1), 2, "sem armas nao ha para onde ir")
