extends TestCase

const GAME_SCENE := "res://tests/support/small_game.tscn"
const GUN_PATH := "Player/Head/Camera/Gun"
const THROW := Vector3(0.0, 3.0, 7.2)

var _gun: Gun
var _player: CharacterBody3D
var _rig: PlayerRig
var _drop: GunDrop
var _arsenal: GunArsenal
var _switch: GunWeaponSwitch


func _start() -> void:
	var game := (load(GAME_SCENE) as PackedScene).instantiate() as Node3D
	spawn(game)
	(game.get_node("Entity") as SpectralEntity).set_entity_enabled(false)
	_gun = game.get_node(GUN_PATH) as Gun
	_player = game.get_node("Player") as CharacterBody3D
	_rig = _player.get_node("Rig") as PlayerRig
	_drop = _gun.get("_drop")
	_arsenal = _gun.get("_arsenal")
	_switch = _gun.get("_switch")
	await _wait(3.0 / 60.0)


func _wait(seconds: float) -> void:
	await tree.create_timer(seconds).timeout


func _throw_player() -> void:
	_rig.captivity.throw_away(THROW)


func _stand_next_to(weapon: DroppedWeapon) -> void:
	_rig.captivity.release()
	_player.global_position = weapon.global_position + Vector3(0.5, 0.9, 0.0)


func test_thrown_player_loses_the_weapon_in_hand() -> void:
	await _start()
	_switch.equip(1)
	_throw_player()
	assert_eq(_drop.lying_weapons().size(), 1, "a arma da mao caiu")
	assert_eq(_drop.lying_weapons()[0].weapon_index, 1, "caiu a arma certa")
	assert_true(not _arsenal.has_weapon(1), "ela saiu do arsenal")
	await _wait(2.0 / 60.0)
	assert_true(not _switch.hand.model.visible, "a mao ficou vazia")


func test_holstered_weapon_does_not_fall() -> void:
	await _start()
	_switch.holster.start_away()
	_throw_player()
	assert_eq(_drop.lying_weapons().size(), 0, "arma no coldre fica com o jogador")
	assert_true(_arsenal.has_weapon(0), "e continua no arsenal")


func test_lost_weapon_cannot_be_drawn_but_the_others_can() -> void:
	await _start()
	_throw_player()
	_rig.captivity.release()
	_switch.put_away_weapon()
	await _wait(3.0 / 60.0)
	assert_true(_switch.holster.holstered, "Q nao saca a arma perdida")
	_switch.cycle(1)
	assert_eq(_arsenal.current_index, 1, "a roda saca a proxima arma")
	_switch.equip(3)
	_switch.holster.amount = 0.0
	_switch.cycle(1)
	assert_eq(_switch.holster.pending_index, 1, "a roda pula a arma perdida")


func test_picking_up_puts_the_weapon_in_hand_with_its_ammo() -> void:
	await _start()
	_arsenal.current_ammo().consume_round()
	_arsenal.current_ammo().consume_round()
	var loaded := _arsenal.current_ammo().loaded
	_throw_player()
	_rig.captivity.release()
	_switch.equip(2)
	_switch.holster.amount = 0.0
	_stand_next_to(_drop.lying_weapons()[0])
	assert_true(_drop.pick_up_nearest(), "pega a arma do chao")
	assert_eq(_arsenal.current_index, 0, "ela vai direto para a mao")
	assert_true(not _switch.holster.holstered, "ja sacada")
	assert_eq(_arsenal.current_ammo().loaded, loaded, "com a municao que tinha")
	assert_true(_arsenal.has_weapon(0), "voltou para o arsenal")
	assert_true(_arsenal.has_weapon(2), "a outra arma continua no arsenal")
	assert_eq(_drop.lying_weapons().size(), 0, "nao sobra copia no chao")
	await tree.create_timer(0.5).timeout
	assert_true(_switch.hand.model.visible, "a arma aparece na mao")
	var firing: GunFiring = _gun.get("_firing")
	firing.shoot(_gun.get_viewport().get_camera_3d(), false, 0.0, 0.0)
	assert_eq(_arsenal.current_ammo().loaded, loaded - 1, "pronta para atirar")


func test_two_throws_lose_two_weapons() -> void:
	await _start()
	_throw_player()
	_rig.captivity.release()
	_switch.equip(2)
	_throw_player()
	assert_eq(_drop.lying_weapons().size(), 2, "as duas armas estao no chao")
	assert_eq(_arsenal.neighbor_index(2, 1), 3, "sobram as outras duas")
	for weapon: DroppedWeapon in _drop.lying_weapons().duplicate():
		_stand_next_to(weapon)
		_drop.pick_up_nearest()
	assert_true(_arsenal.has_weapon(0), "pegou a primeira")
	assert_true(_arsenal.has_weapon(2), "pegou a segunda")


func test_losing_every_weapon_is_harmless() -> void:
	await _start()
	for weapon_index: int in _arsenal.weapons.size():
		_switch.equip(weapon_index)
		_throw_player()
		_rig.captivity.release()
	_switch.cycle(1)
	await _wait(3.0 / 60.0)
	assert_true(_switch.holster.holstered, "sem armas a mao fica vazia")


func test_throw_during_reload_cancels_it() -> void:
	await _start()
	var reloader: GunReloader = _gun.get("_reloader")
	for weapon_index: int in _arsenal.weapons.size():
		_switch.equip(weapon_index)
		var ammo := _arsenal.current_ammo()
		ammo.consume_round()
		ammo.consume_round()
		var loaded := ammo.loaded
		_gun.call("_start_reload")
		await tree.create_timer(0.3).timeout
		var rest := _switch.hand.magazine_rest
		_throw_player()
		_rig.captivity.release()
		var weapon: DroppedWeapon = _drop.lying_weapons()[-1]
		var magazine := weapon.find_child("Carregador", true, false) as Node3D
		assert_true(not reloader.reloading, "arma %d parou de recarregar" % weapon_index)
		assert_near(
			magazine.position.distance_to(rest), 0.0, 0.001, "carregador %d no lugar" % weapon_index
		)
		await tree.create_timer(0.3).timeout
		assert_eq(ammo.loaded, loaded, "arma %d nao ganhou bala no chao" % weapon_index)


func test_throw_during_ammo_check_and_aim_resets_the_view() -> void:
	await _start()
	var check: AmmoCheck = _gun.get("_check")
	check.start_chamber_check(false)
	_gun.aim.amount = 1.0
	await _wait(10.0 / 60.0)
	_throw_player()
	assert_eq(check.amount, 0.0, "a conferencia parou")
	assert_eq(_gun.aim.amount, 0.0, "a mira parou")
	await _wait(2.0 / 60.0)
	assert_true(not _gun.scope_overlay.visible, "sem luneta na tela")


func test_weapon_is_only_picked_up_from_close_by() -> void:
	await _start()
	_throw_player()
	var weapon: DroppedWeapon = _drop.lying_weapons()[0]
	weapon.return_to_safe_place()
	_player.global_position = weapon.global_position + Vector3.UP
	assert_true(not _drop.pick_up_nearest(), "caido no chao nao pega a arma")
	_stand_next_to(weapon)
	_player.global_position += Vector3.RIGHT * 1.8
	assert_true(not _drop.pick_up_nearest(), "longe da arma nada acontece")
	assert_true(not _arsenal.has_weapon(0), "e ela continua perdida")
	_stand_next_to(weapon)
	assert_true(_drop.pick_up_nearest(), "perto da arma ela vem para a mao")


func test_dead_player_does_not_pick_up() -> void:
	await _start()
	_throw_player()
	_stand_next_to(_drop.lying_weapons()[0])
	_gun.stop_on_death()
	assert_true(not _drop.pick_up_nearest(), "morto nao pega a arma")


func test_no_text_appears_near_the_weapon() -> void:
	await _start()
	_throw_player()
	_stand_next_to(_drop.lying_weapons()[0])
	await _wait(2.0 / 60.0)
	assert_eq(_gun.find_children("*", "Label", true, false).size(), 0, "sem legenda na tela")


func test_dropped_weapons_leave_with_the_scene() -> void:
	await _start()
	_throw_player()
	var weapon: DroppedWeapon = _drop.lying_weapons()[0]
	var captivity := _rig.captivity
	cleanup()
	await _wait(2.0 / 60.0)
	assert_true(not is_instance_valid(weapon), "a arma do chao sai junto com a cena")
	assert_eq(captivity.thrown.get_connections().size(), 0, "nenhum sinal fica pendurado")
