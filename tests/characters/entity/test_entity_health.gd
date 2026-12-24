extends TestCase


func test_each_weapon_needs_its_own_number_of_shots() -> void:
	assert_eq(_shots_to_kill(WeaponCatalog.pistol_1911()), 6, "pistola")
	assert_eq(_shots_to_kill(WeaponCatalog.boito_pump()), 3, "espingarda de perto")
	assert_eq(_shots_to_kill(WeaponCatalog.carbine_22()), 14, "carabina .22")
	assert_eq(_shots_to_kill(WeaponCatalog.hunting_rifle()), 2, "rifle de caca")


func test_hunter_is_tougher_than_vulto() -> void:
	assert_true(EntityHealth.HUNTER_HEALTH > EntityHealth.VULTO_HEALTH, "Hunter aguenta mais")
	var health := EntityHealth.new()
	health.lose(EntityHealth.VULTO_HEALTH)
	assert_true(health.is_gone(), "a vida acaba")
	health.restore(true)
	assert_near(health.remaining, EntityHealth.HUNTER_HEALTH, 0.01, "volta cheia")


func _shots_to_kill(weapon: WeaponStats) -> int:
	var health := EntityHealth.new()
	health.restore(false)
	var damage_per_shot := WeaponDamage.at_distance(weapon, 5.0) * weapon.pellets
	var shots := 0
	while not health.is_gone():
		health.lose(damage_per_shot)
		shots += 1
	return shots
