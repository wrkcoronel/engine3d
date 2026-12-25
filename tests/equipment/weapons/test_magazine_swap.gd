extends TestCase

const GAME := preload("res://tests/support/small_game.tscn")
const WITH_MAGAZINE: Array[int] = [0, 2, 3]
const SHOTGUN := 1
const FRAME := 1.0 / 60.0
const LONGEST_WAIT := 9.0
const WIDE_SCREENS: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2560, 1080)]

var _game: Node3D
var _gun: Gun
var _switch: GunWeaponSwitch
var _reloader: GunReloader
var _camera: Camera3D
var _rig: PlayerRig


func test_new_magazine_comes_from_outside_the_view() -> void:
	await _start()
	var screen_before := tree.root.size
	for screen: Vector2i in WIDE_SCREENS:
		tree.root.size = screen
		for index: int in WITH_MAGAZINE:
			await _reload(index, 0)
			await _wait_for_swap(_reloader.swap().handling.leaves_pocket_at)
			_assert_out_of_view(_magazine_corners(), "arma %d: pente novo" % index)
			assert_true(not _sees(_left_palm()), "arma %d: mao fora da tela" % index)
	tree.root.size = screen_before


func test_hand_carries_the_new_magazine_all_the_way() -> void:
	await _start()
	for index: int in WITH_MAGAZINE:
		await _reload(index, 0)
		await _wait_for_swap(_reloader.swap().handling.leaves_pocket_at)
		assert_true(_switch.hand.magazine.visible, "arma %d: pente na mao" % index)
		var carried := _palm_in_magazine()
		while _reloader.steps_progress() < _reloader.swap().handling.reaches_well_at:
			await tree.process_frame
			var slipped := _palm_in_magazine().distance_to(carried)
			assert_true(slipped < 0.005, "arma %d: soltou %.3f m" % [index, slipped])


func test_old_magazine_falls_to_the_ground() -> void:
	await _start()
	for index: int in WITH_MAGAZINE:
		var before := _on_the_ground().size()
		await _reload(index, 0)
		await _wait_for_swap(_reloader.swap().handling.thrown_at + 0.02)
		var thrown := _on_the_ground()
		assert_eq(thrown.size(), before + 1, "arma %d: jogou um pente" % index)
		var magazine := thrown[-1]
		var height := magazine.global_position.y
		await _wait(1.2)
		assert_true(magazine.global_position.y < height - 0.5, "arma %d: caiu" % index)
		assert_true(magazine.global_position.y > -0.05, "arma %d: ficou no chao" % index)


func test_thrown_magazine_shows_the_rounds_it_still_had() -> void:
	await _start()
	for rounds: int in [0, 4]:
		var in_the_chamber := mini(rounds, 1)
		await _reload(0, rounds + in_the_chamber)
		await _wait_for_swap(_reloader.swap().handling.thrown_at + 0.02)
		var thrown := _on_the_ground()[-1]
		var top := thrown.find_child(MagazineRoundsView.TOP_ROUND, true, false) as Node3D
		assert_eq(top.visible, rounds > 0, "pente jogado com %d balas" % rounds)


func test_thrown_magazines_do_not_pile_up() -> void:
	await _start()
	var thrower := _reloader.swap().thrower
	for throw: int in MagazineThrower.MOST_ON_THE_GROUND + 3:
		thrower.throw_copy(_switch.hand.magazine, Vector3.ZERO)
	await tree.process_frame
	assert_eq(_on_the_ground().size(), MagazineThrower.MOST_ON_THE_GROUND, "sobram os ultimos")


func test_checking_the_ammo_keeps_the_same_magazine() -> void:
	await _start()
	var check: AmmoCheck = _gun.get("_check")
	for index: int in WITH_MAGAZINE:
		_hold(index)
		var loaded := _ammo().loaded
		check.amount = 1.0
		await _wait(0.5)
		assert_true(_switch.hand.magazine.visible, "arma %d: o pente continua" % index)
		assert_eq(_ammo().loaded, loaded, "arma %d: mesma municao" % index)
	assert_eq(_on_the_ground().size(), 0, "conferir nao joga pente fora")


func test_shot_after_the_throw_hurries_the_new_magazine_in() -> void:
	await _start()
	for index: int in WITH_MAGAZINE:
		await _reload(index, 3)
		var reserve := _ammo().reserve
		await _wait_for_swap(_reloader.swap().handling.thrown_at + 0.03)
		var seconds := _reloader.interrupt(_gun.create_tween())
		assert_true(seconds < 0.45, "arma %d: coloca correndo (%.2f s)" % [index, seconds])
		var distance := _magazine_from_rest()
		assert_true(distance > 0.05, "arma %d: o velho nao volta de repente" % index)
		await _wait(seconds + 0.1)
		assert_near(_magazine_from_rest(), 0.0, 0.0001, "arma %d: pente no lugar" % index)
		assert_true(_switch.hand.magazine.visible, "arma %d: com pente" % index)
		assert_eq(_ammo().loaded, 3, "arma %d: nao ganha bala" % index)
		assert_eq(_ammo().reserve, reserve, "arma %d: nao perde bala" % index)


func test_putting_the_gun_away_lets_go_of_the_new_magazine() -> void:
	await _start()
	for index: int in WITH_MAGAZINE:
		await _reload(index, 3)
		await _wait_for_swap(_reloader.swap().handling.reaches_well_at - 0.03)
		var last := _on_the_ground()[-1]
		_switch.put_away_weapon()
		assert_true(_on_the_ground()[-1] != last, "arma %d: o novo cai da mao" % index)
		assert_true(not _switch.hand.magazine.visible, "arma %d: sai sem pente" % index)
		await _wait(0.8)
		_switch.switch_to(index)
		await _wait(0.6)
		assert_true(_switch.hand.magazine.visible, "arma %d: volta com pente" % index)
		assert_eq(_ammo().loaded, 3, "arma %d: mesma municao" % index)


func test_grab_in_the_middle_of_the_swap_leaves_the_gun_ready() -> void:
	await _start()
	await _reload(0, 3)
	await _wait_for_swap(_reloader.swap().handling.thrown_at + 0.03)
	var eyes := _camera.global_position
	_rig.captivity.hold(eyes, eyes + Vector3.FORWARD, 0.0)
	await _wait(1.0)
	assert_true(not _reloader.is_busy(), "agarrado para de recarregar")
	_rig.captivity.release()
	await _wait(1.0)
	assert_true(_switch.hand.magazine.visible, "a arma volta com pente")
	assert_eq(_ammo().loaded, 3, "sem ganhar bala")


func test_partial_reload_counts_when_the_magazine_is_seated() -> void:
	await _start()
	await _reload(0, 3)
	await _wait_for_swap(MagazineHandling.SEATED_AT + 0.02)
	assert_true(_ammo().is_full(), "encaixou, ja esta carregada")


func test_shells_come_from_outside_the_view() -> void:
	await _start()
	await _reload(SHOTGUN, 3)
	while _reloader.pose.shell_progress <= 0.0:
		await tree.process_frame
	var shell := _switch.hand.model.get_node(ShellReload.SHELL_PATH) as Node3D
	assert_true(not _sees(shell.global_position), "cartucho comeca fora da tela")
	assert_true(not _sees(_left_palm()), "mao comeca fora da tela")


func test_fumbled_reload_takes_longer_and_loads_everything() -> void:
	await _start()
	(_game.get_node("Entity") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	for index: int in _switch.models.size():
		_hold(index)
		_rig.fear = 1.0
		_reloader.random.seed = 3
		_ammo().loaded = 0
		var total := _ammo().reserve
		var full := mini(_ammo().full_load(), total)
		_gun.call("_start_reload")
		var calm := _switch.current_weapon().reload_time * ReloadFumble.SLOWEST
		assert_true(_reloader.duration() > calm + 0.3, "arma %d: errou e demorou" % index)
		await _wait_until_loaded()
		assert_eq(_ammo().loaded, full, "arma %d: carregou tudo" % index)
		assert_eq(_ammo().loaded + _ammo().reserve, total, "arma %d: nada se perdeu" % index)


func _start() -> void:
	_game = GAME.instantiate() as Node3D
	spawn(_game)
	(_game.get_node("Entity") as SpectralEntity).set_entity_enabled(false)
	_camera = _game.get_node("Player/Head/Camera") as Camera3D
	_camera.fov = 65.0
	_gun = _camera.get_node("Gun") as Gun
	_switch = _gun.get("_switch")
	_reloader = _gun.get("_reloader")
	_rig = _gun.get("_rig")
	await _wait(0.2)


func _hold(index: int) -> void:
	_switch.equip(index)
	_switch.holster.amount = 0.0


func _reload(index: int, loaded_rounds: int) -> void:
	_hold(index)
	_ammo().loaded = loaded_rounds
	await _wait(0.1)
	_gun.call("_start_reload")


func _wait(seconds: float) -> void:
	await tree.create_timer(seconds).timeout


func _wait_for_swap(share: float) -> void:
	while _reloader.reloading and _reloader.steps_progress() < share:
		await tree.process_frame
	await tree.process_frame


func _wait_until_loaded() -> void:
	var waited := 0.0
	while _reloader.reloading and waited < LONGEST_WAIT:
		await tree.process_frame
		waited += tree.root.get_process_delta_time()


func _ammo() -> WeaponAmmo:
	var arsenal: GunArsenal = _gun.get("_arsenal")
	return arsenal.current_ammo()


func _on_the_ground() -> Array[FallingProp]:
	return _reloader.swap().thrower.on_the_ground()


func _magazine_from_rest() -> float:
	return _switch.hand.magazine.position.distance_to(_switch.hand.magazine_rest)


func _left_palm() -> Vector3:
	var anchor: HeldItemAnchor = _gun.get("_held_item")
	return anchor.hands[HeldItemAnchor.LEFT_HAND].palm.origin


func _palm_in_magazine() -> Vector3:
	return _switch.hand.magazine.global_transform.affine_inverse() * _left_palm()


func _magazine_corners() -> PackedVector3Array:
	var magazine := _switch.hand.magazine as MeshInstance3D
	var corners := PackedVector3Array()
	for corner: int in 8:
		corners.append(magazine.global_transform * magazine.get_aabb().get_endpoint(corner))
	return corners


func _assert_out_of_view(points: PackedVector3Array, label: String) -> void:
	for point: Vector3 in points:
		assert_true(not _sees(point), label + " fora da tela")


func _sees(point: Vector3) -> bool:
	return _camera.is_position_in_frustum(point)
