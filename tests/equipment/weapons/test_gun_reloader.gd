extends TestCase

const GUN := preload("res://contexts/equipment/weapons/gun.tscn")
const STEP := 0.01


func test_only_an_empty_magazine_gun_is_racked_at_the_end() -> void:
	for stats: WeaponStats in WeaponCatalog.all():
		if stats.loads_shell_by_shell():
			continue
		var with_round := _largest_rack(stats, 1)
		var empty := _largest_rack(stats, 0)
		assert_eq(with_round, 0.0, stats.model_name + " com bala na camara nao mexe na peca")
		assert_true(empty > 0.9, stats.model_name + " vazia arma no fim")


func test_shotgun_is_always_pumped_after_the_last_shell() -> void:
	var stats := WeaponCatalog.boito_pump()
	for loaded_rounds: int in [0, 1, 4]:
		var reloader := _start(stats, loaded_rounds)
		var tween: Tween = reloader.get_meta("tween")
		var largest := 0.0
		while reloader.reloading:
			var share := reloader.rack_share()
			if share > 0.0:
				assert_near(reloader.pose.turn, 0.0, 0.05, "so puxa com a arma desvirada")
				assert_true(not reloader.pose.has_shell(), "so puxa depois do ultimo cartucho")
			largest = maxf(largest, share)
			tween.custom_step(STEP)
		assert_true(largest > 0.9, "com %d na arma puxa a telha" % loaded_rounds)


func test_pump_sound_plays_after_the_last_shell() -> void:
	var stats := WeaponCatalog.boito_pump()
	var reloader := _start(stats, 4)
	var tween: Tween = reloader.get_meta("tween")
	var sounds: GunSounds = reloader.get_meta("sounds")
	assert_true(not sounds.pump.playing, "calada enquanto coloca cartucho")
	while reloader.rack_share() < 0.1:
		tween.custom_step(STEP)
	assert_true(sounds.pump.playing, "toca quando a telha comeca a andar")


func test_reload_takes_the_time_of_the_catalog() -> void:
	for stats: WeaponStats in WeaponCatalog.all():
		for loaded_rounds: int in [0, 1]:
			var expected := stats.reload_time
			if stats.loads_shell_by_shell():
				expected += stats.shell_reload_time * (_full_ammo(stats).loaded - loaded_rounds)
			var spent := _reload_seconds(stats, loaded_rounds)
			assert_near(spent, expected, STEP * 2.0, stats.model_name + " recarrega no mesmo tempo")


func test_magazine_comes_back_full() -> void:
	for stats: WeaponStats in WeaponCatalog.all():
		if stats.loads_shell_by_shell():
			continue
		var ammo := _full_ammo(stats)
		ammo.loaded = 3
		var reloader := _start_with(stats, ammo)
		var tween: Tween = reloader.get_meta("tween")
		assert_eq(reloader.magazine_rounds(ammo), 2, stats.model_name + " sai com o que tinha")
		while not reloader.swap().has_thrown_the_old_one():
			tween.custom_step(STEP)
		var rounds := reloader.magazine_rounds(ammo)
		assert_eq(rounds, stats.magazine_capacity, stats.model_name + " volta com o pente cheio")
		assert_true(reloader.magazine_is_out(), stats.model_name + " mostra as balas do pente")


func test_magazine_is_seated_when_the_reload_ends() -> void:
	for stats: WeaponStats in WeaponCatalog.all():
		var reloader := _start(stats, 0)
		var tween: Tween = reloader.get_meta("tween")
		while reloader.reloading:
			tween.custom_step(STEP)
		var model := reloader.get_meta("model") as Node3D
		var magazine := model.get_node(WeaponInHand.MAGAZINE_PATH) as Node3D
		var rest: Vector3 = reloader.get_meta("magazine_rest")
		var distance := magazine.position.distance_to(rest)
		assert_near(distance, 0.0, 0.0001, stats.model_name + " pente no lugar")
		assert_true(not reloader.magazine_is_out(), stats.model_name + " esconde as balas")


func _largest_rack(stats: WeaponStats, loaded_rounds: int) -> float:
	var reloader := _start(stats, loaded_rounds)
	var tween: Tween = reloader.get_meta("tween")
	var largest := 0.0
	while reloader.reloading:
		largest = maxf(largest, reloader.rack_share())
		tween.custom_step(STEP)
	return largest


func _reload_seconds(stats: WeaponStats, loaded_rounds: int) -> float:
	var reloader := _start(stats, loaded_rounds)
	var tween: Tween = reloader.get_meta("tween")
	var seconds := 0.0
	while reloader.reloading:
		tween.custom_step(STEP)
		seconds += STEP
	return seconds


func _start(stats: WeaponStats, loaded_rounds: int) -> GunReloader:
	var ammo := _full_ammo(stats)
	ammo.loaded = loaded_rounds
	return _start_with(stats, ammo)


func _start_with(stats: WeaponStats, ammo: WeaponAmmo) -> GunReloader:
	var gun := GUN.instantiate()
	spawn(gun)
	gun.process_mode = Node.PROCESS_MODE_DISABLED
	var model := gun.get_node(stats.model_name) as Node3D
	var magazine := model.get_node(WeaponInHand.MAGAZINE_PATH) as Node3D
	var reloader := GunReloader.new()
	reloader.attach(model, magazine, magazine.position)
	var tween := tree.create_tween()
	reloader.start(tween, stats, ammo, gun.get_node("Sounds") as GunSounds, func() -> void: pass)
	tween.pause()
	reloader.set_meta("tween", tween)
	reloader.set_meta("model", model)
	reloader.set_meta("magazine_rest", magazine.position)
	reloader.set_meta("sounds", gun.get_node("Sounds"))
	return reloader


func _full_ammo(stats: WeaponStats) -> WeaponAmmo:
	return WeaponAmmo.full(stats.magazine_capacity, stats.starting_reserve)
