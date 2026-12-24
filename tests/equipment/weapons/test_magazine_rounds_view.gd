extends TestCase

const GUN := preload("res://contexts/equipment/weapons/gun.tscn")


func test_top_round_shows_only_with_the_magazine_out_and_loaded() -> void:
	for stats: WeaponStats in [WeaponCatalog.pistol_1911(), WeaponCatalog.carbine_22()]:
		var model := _prepared_model(stats)
		var top_round := model.find_child(MagazineRoundsView.TOP_ROUND, true, false) as Node3D
		MagazineRoundsView.update(model, 3, true)
		assert_true(top_round.visible, stats.model_name + " fora e com bala mostra a bala")
		MagazineRoundsView.update(model, 0, true)
		assert_true(not top_round.visible, stats.model_name + " fora e vazio nao mostra bala")
		MagazineRoundsView.update(model, 3, false)
		assert_true(not top_round.visible, stats.model_name + " dentro da arma esconde a bala")


func _prepared_model(stats: WeaponStats) -> Node3D:
	var gun := GUN.instantiate()
	spawn(gun)
	gun.process_mode = Node.PROCESS_MODE_DISABLED
	return gun.get_node(stats.model_name) as Node3D
